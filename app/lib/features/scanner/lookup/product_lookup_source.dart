import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

class ProductLookupResult {
  final String barcode;
  final String name;
  final String? brand;
  final String? quantityLabel;
  final String? imageUrl;
  final String? photoPath;
  final String? categoryKey;
  final String source; // 'user' | 'seed' | 'off'
  final DateTime? lastPriceDate;
  final int? lastPriceCents;

  const ProductLookupResult({
    required this.barcode,
    required this.name,
    this.brand,
    this.quantityLabel,
    this.imageUrl,
    this.photoPath,
    this.categoryKey,
    required this.source,
    this.lastPriceDate,
    this.lastPriceCents,
  });
}

abstract class ProductLookupSource {
  Future<ProductLookupResult?> lookup(String barcode);
}

/// 1. User Catalog Source: looks up previously registered products and price history
class UserCatalogSource implements ProductLookupSource {
  final AppDatabase db;

  UserCatalogSource(this.db);

  @override
  Future<ProductLookupResult?> lookup(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    final rows = await (db.select(db.products)
          ..where((tbl) => tbl.barcode.equals(cleanBarcode) & tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])
          ..limit(5))
        .get();

    if (rows.isEmpty) return null;
    final product = rows.first;

    String? resolvedPhotoPath =
        (product.photoPath != null && product.photoPath!.trim().isNotEmpty) ? product.photoPath : null;
    String? resolvedImageUrl =
        (product.imageUrl != null && product.imageUrl!.trim().isNotEmpty) ? product.imageUrl : null;
    if (resolvedPhotoPath == null || resolvedImageUrl == null) {
      for (final r in rows.skip(1)) {
        if (resolvedPhotoPath == null && r.photoPath != null && r.photoPath!.trim().isNotEmpty) {
          resolvedPhotoPath = r.photoPath;
        }
        if (resolvedImageUrl == null && r.imageUrl != null && r.imageUrl!.trim().isNotEmpty) {
          resolvedImageUrl = r.imageUrl;
        }
      }
    }

    // Check latest price record for AC7.2
    final lastPriceRecord =
        await (db.select(db.priceRecords)
              ..where((tbl) => tbl.productId.equals(product.id))
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.recordedAt)])
              ..limit(1))
            .getSingleOrNull();

    return ProductLookupResult(
      barcode: cleanBarcode,
      name: product.name,
      brand: product.brand,
      quantityLabel: product.quantityLabel,
      imageUrl: resolvedImageUrl,
      photoPath: resolvedPhotoPath,
      categoryKey: product.categoryKey,
      source: 'user',
      lastPriceDate: lastPriceRecord?.recordedAt,
      lastPriceCents: lastPriceRecord?.priceCents,
    );
  }
}

/// 2. Seed Source: looks up products in the local embedded seed SQLite database
class SeedSource implements ProductLookupSource {
  final Future<ProductLookupResult?> Function(String barcode)? customLookup;
  sqlite.Database? _seedDb;
  bool _initialized = false;

  SeedSource({this.customLookup});

  Future<void> _ensureLoaded() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final docDir = await getApplicationDocumentsDirectory();
      final targetFile = File(p.join(docDir.path, 'seed_products.sqlite'));

      if (!await targetFile.exists()) {
        final byteData = await rootBundle.load('assets/db/seed_products.sqlite');
        await targetFile.writeAsBytes(
          byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
          flush: true,
        );
      }

      if (await targetFile.exists()) {
        _seedDb = sqlite.sqlite3.open(targetFile.path, mode: sqlite.OpenMode.readOnly);
      }
    } catch (_) {
      // Graceful fallback if asset not accessible (e.g. in pure unit test environment)
    }
  }

  @override
  Future<ProductLookupResult?> lookup(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    if (customLookup != null) {
      return customLookup!(cleanBarcode);
    }

    await _ensureLoaded();
    if (_seedDb == null) return null;

    try {
      final statement = _seedDb!.prepare(
        'SELECT name, brand, quantity, category_key FROM products WHERE barcode = ? LIMIT 1',
      );
      final results = statement.select([cleanBarcode]);
      statement.close();

      if (results.isNotEmpty) {
        final row = results.first;
        return ProductLookupResult(
          barcode: cleanBarcode,
          name: row['name'] as String,
          brand: row['brand'] as String?,
          quantityLabel: row['quantity'] as String?,
          categoryKey: row['category_key'] as String?,
          source: 'seed',
        );
      }
    } catch (_) {}

    return null;
  }

  void dispose() {
    _seedDb?.dispose();
    _seedDb = null;
  }
}

/// 3. Open Food Facts Source: calls the OFF REST API v2 with a 5s timeout and specific User-Agent
class OpenFoodFactsSource implements ProductLookupSource {
  final http.Client client;
  final bool _ownsClient;
  final Duration timeout;

  OpenFoodFactsSource({http.Client? client, this.timeout = const Duration(seconds: 5)})
    : client = client ?? http.Client(),
      _ownsClient = client == null;

  void dispose() {
    if (_ownsClient) {
      client.close();
    }
  }

  static const String userAgent = 'DispensaLivre/0.1 (Android; contact@dispensalivre.app)';

  @override
  Future<ProductLookupResult?> lookup(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v2/product/$cleanBarcode?fields=product_name,product_name_pt,brands,quantity,categories_tags,image_front_small_url',
    );

    try {
      final response = await client
          .get(uri, headers: {'User-Agent': userAgent, 'Accept': 'application/json'})
          .timeout(timeout);

      if (response.statusCode != 200) {
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = data['status'];
      if (status != 1 && status != 'success') {
        return null;
      }

      final product = data['product'] as Map<String, dynamic>?;
      if (product == null) return null;

      final namePt = product['product_name_pt'] as String?;
      final name = product['product_name'] as String?;
      final resolvedName = (namePt != null && namePt.trim().isNotEmpty)
          ? namePt.trim()
          : (name != null && name.trim().isNotEmpty ? name.trim() : null);

      if (resolvedName == null) return null;

      final brand = (product['brands'] as String?)?.trim();
      final quantity = (product['quantity'] as String?)?.trim();
      final imageUrl = product['image_front_small_url'] as String?;
      final categoriesTags = (product['categories_tags'] as List<dynamic>?)?.cast<String>() ?? [];

      final categoryKey = _mapCategoriesToKey(categoriesTags);

      return ProductLookupResult(
        barcode: cleanBarcode,
        name: resolvedName,
        brand: brand?.isNotEmpty == true ? brand : null,
        quantityLabel: quantity?.isNotEmpty == true ? quantity : null,
        imageUrl: imageUrl?.isNotEmpty == true ? imageUrl : null,
        categoryKey: categoryKey,
        source: 'off',
      );
    } catch (_) {
      // Timeout, offline, or JSON decode failure
      return null;
    }
  }

  static String _mapCategoriesToKey(List<String> tags) {
    for (final tag in tags) {
      final lower = tag.toLowerCase();
      if (lower.contains('dairies') ||
          lower.contains('milk') ||
          lower.contains('cheese') ||
          lower.contains('yogurt') ||
          lower.contains('leite') ||
          lower.contains('queijo')) {
        return 'dairy';
      }
      if (lower.contains('meat') ||
          lower.contains('carne') ||
          lower.contains('fish') ||
          lower.contains('peixe') ||
          lower.contains('poultry')) {
        return 'meat';
      }
      if (lower.contains('bread') ||
          lower.contains('pao') ||
          lower.contains('pão') ||
          lower.contains('bakery') ||
          lower.contains('cake') ||
          lower.contains('bolo')) {
        return 'bakery';
      }
      if (lower.contains('fruit') ||
          lower.contains('fruta') ||
          lower.contains('vegetable') ||
          lower.contains('legume') ||
          lower.contains('verdura')) {
        return 'produce';
      }
      if (lower.contains('frozen') || lower.contains('congelad')) {
        return 'frozen';
      }
      if (lower.contains('beverage') ||
          lower.contains('drink') ||
          lower.contains('bebida') ||
          lower.contains('juice') ||
          lower.contains('suco') ||
          lower.contains('refrigerante')) {
        return 'beverages';
      }
      if (lower.contains('cereal') ||
          lower.contains('grain') ||
          lower.contains('grao') ||
          lower.contains('grão') ||
          lower.contains('rice') ||
          lower.contains('arroz') ||
          lower.contains('pasta') ||
          lower.contains('massa')) {
        return 'grains';
      }
      if (lower.contains('canned') || lower.contains('enlatad') || lower.contains('conserva')) {
        return 'canned';
      }
      if (lower.contains('sauce') ||
          lower.contains('molho') ||
          lower.contains('spice') ||
          lower.contains('tempero') ||
          lower.contains('condiment')) {
        return 'condiments';
      }
      if (lower.contains('snack') ||
          lower.contains('biscuit') ||
          lower.contains('biscoito') ||
          lower.contains('bolacha') ||
          lower.contains('chocolate') ||
          lower.contains('sweet') ||
          lower.contains('doce')) {
        return 'snacks';
      }
    }
    return 'other';
  }
}

/// Cascade Chain: UserCatalog -> SeedSource -> OpenFoodFactsSource
class ProductLookupService {
  final List<ProductLookupSource> sources;

  ProductLookupService({required this.sources});

  factory ProductLookupService.standard({required AppDatabase db, http.Client? client}) {
    return ProductLookupService(
      sources: [
        UserCatalogSource(db),
        SeedSource(),
        OpenFoodFactsSource(client: client),
      ],
    );
  }

  Future<ProductLookupResult?> lookup(String barcode) async {
    for (final source in sources) {
      try {
        final result = await source.lookup(barcode);
        if (result != null) {
          return result;
        }
      } catch (_) {
        // Continue to next source in chain
      }
    }
    return null;
  }
  void dispose() {
    for (final source in sources) {
      if (source is SeedSource) {
        source.dispose();
      } else if (source is OpenFoodFactsSource) {
        source.dispose();
      }
    }
  }
}

final productLookupServiceProvider = Provider<ProductLookupService>((ref) {
  final db = ref.watch(databaseProvider);
  final service = ProductLookupService.standard(db: db);
  ref.onDispose(service.dispose);
  return service;
});
