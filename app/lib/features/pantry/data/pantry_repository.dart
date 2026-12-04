import 'package:drift/drift.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';

class PantryItemWithProduct {
  final PantryItem item;
  final Product product;
  final Category? category;

  PantryItemWithProduct({required this.item, required this.product, this.category});
}

/// A product to put in the pantry, as collected by a bulk import.
class NewPantryEntry {
  final String name;
  final String? barcode;
  final String? brand;
  final String? quantityLabel;
  final String? imageUrl;
  final String? categoryKey;
  final int quantity;
  final int? priceCents;
  final DateTime? expirationDate;
  final String location;

  const NewPantryEntry({
    required this.name,
    this.barcode,
    this.brand,
    this.quantityLabel,
    this.imageUrl,
    this.categoryKey,
    required this.quantity,
    this.priceCents,
    this.expirationDate,
    this.location = 'pantry',
  });
}

class PantryRepository {
  final AppDatabase db;
  final Clock clock;

  PantryRepository(this.db, {this.clock = const SystemClock()});

  Stream<List<PantryItemWithProduct>> watchActiveItems({String? locationFilter, String? categoryFilter}) {
    final query = db.select(db.pantryItems).join([
      innerJoin(db.products, db.products.id.equalsExp(db.pantryItems.productId)),
      leftOuterJoin(db.categories, db.categories.key.equalsExp(db.products.categoryKey)),
    ]);

    query.where(db.pantryItems.status.equals('active'));
    if (locationFilter != null && locationFilter != 'all') {
      query.where(db.pantryItems.location.equals(locationFilter));
    }
    if (categoryFilter != null && categoryFilter != 'all') {
      query.where(db.products.categoryKey.equals(categoryFilter));
    }

    query.orderBy([
      // Items with expiry first, sorted soonest to expire
      OrderingTerm(expression: db.pantryItems.expirationDate.isNull(), mode: OrderingMode.asc),
      OrderingTerm(expression: db.pantryItems.expirationDate, mode: OrderingMode.asc),
    ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return PantryItemWithProduct(
          item: row.readTable(db.pantryItems),
          product: row.readTable(db.products),
          category: row.readTableOrNull(db.categories),
        );
      }).toList();
    });
  }

  Future<int> addProductAndItem({
    required String name,
    String? barcode,
    String? brand,
    String? quantityLabel,
    String? imageUrl,
    String? photoPath,
    String? categoryKey,
    String source = 'manual',
    required int quantity,
    int? priceCents,
    DateTime? expirationDate,
    String location = 'pantry',
  }) {
    return db.transaction(
      () => _insertProductAndItem(
        name: name,
        barcode: barcode,
        brand: brand,
        quantityLabel: quantityLabel,
        imageUrl: imageUrl,
        photoPath: photoPath,
        categoryKey: categoryKey,
        source: source,
        quantity: quantity,
        priceCents: priceCents,
        expirationDate: expirationDate,
        location: location,
      ),
    );
  }

  /// Saves every product of a receipt at once: all of them or none.
  ///
  /// Products without a barcode reuse an earlier product of the same name, so
  /// buying "Banana prata" every week keeps one product with several dates.
  Future<List<int>> addReceiptItems(List<NewPantryEntry> entries) {
    return db.transaction(() async {
      final ids = <int>[];
      for (final e in entries) {
        ids.add(
          await _insertProductAndItem(
            name: e.name,
            barcode: e.barcode,
            brand: e.brand,
            quantityLabel: e.quantityLabel,
            imageUrl: e.imageUrl,
            categoryKey: e.categoryKey,
            source: 'receipt',
            quantity: e.quantity,
            priceCents: e.priceCents,
            expirationDate: e.expirationDate,
            location: e.location,
            matchByName: true,
          ),
        );
      }
      return ids;
    });
  }

  /// The category the user already gave each of these product names, so a
  /// product bought again (same receipt description) lands where they put it
  /// last time. Keys are lower-cased names; "other" is not worth repeating.
  Future<Map<String, String>> knownCategoriesByName(Iterable<String> names) async {
    final wanted = {for (final n in names) n.trim().toLowerCase()}..remove('');
    if (wanted.isEmpty) return const {};
    final rows =
        await (db.select(db.products)
              ..where((t) => t.name.lower().isIn(wanted) & t.categoryKey.isNotNull())
              ..orderBy([(t) => OrderingTerm.desc(t.id)]))
            .get();
    final out = <String, String>{};
    for (final p in rows) {
      final key = p.categoryKey;
      if (key == null || key == 'other') continue;
      out.putIfAbsent(p.name.toLowerCase(), () => key);
    }
    return out;
  }

  Future<int> _insertProductAndItem({
    required String name,
    String? barcode,
    String? brand,
    String? quantityLabel,
    String? imageUrl,
    String? photoPath,
    String? categoryKey,
    String source = 'manual',
    required int quantity,
    int? priceCents,
    DateTime? expirationDate,
    String location = 'pantry',
    bool matchByName = false,
  }) async {
    // 1. Check if product already exists by barcode (or by name, for receipts)
    Product? existing;
    if (barcode != null && barcode.isNotEmpty) {
      existing = await (db.select(db.products)..where((tbl) => tbl.barcode.equals(barcode))).getSingleOrNull();
    } else if (matchByName) {
      existing =
          await (db.select(db.products)
                ..where((tbl) => tbl.barcode.isNull() & tbl.name.lower().equals(name.toLowerCase()))
                ..limit(1))
              .getSingleOrNull();
    }

    int prodId;
    if (existing != null) {
      prodId = existing.id;
      if (photoPath != null && photoPath.isNotEmpty) {
        await (db.update(
          db.products,
        )..where((tbl) => tbl.id.equals(prodId))).write(ProductsCompanion(photoPath: Value(photoPath)));
      }
    } else {
      prodId = await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              name: name,
              barcode: Value(barcode),
              brand: Value(brand),
              quantityLabel: Value(quantityLabel),
              imageUrl: Value(imageUrl),
              photoPath: Value(photoPath),
              categoryKey: Value(categoryKey),
              source: Value(source),
            ),
          );
    }

    // 2. Insert pantry item
    final itemId = await db
        .into(db.pantryItems)
        .insert(
          PantryItemsCompanion.insert(
            productId: prodId,
            quantity: Value(quantity),
            priceCents: Value(priceCents),
            expirationDate: Value(expirationDate),
            location: Value(location),
            status: const Value('active'),
          ),
        );

    // 3. Insert price record if price was provided
    if (priceCents != null) {
      await db.into(db.priceRecords).insert(PriceRecordsCompanion.insert(productId: prodId, priceCents: priceCents));
    }

    return itemId;
  }

  /// "Usei 1": takes one unit, or finishes the item when it was the last one.
  ///
  /// Read and write run in one transaction so two quick taps cannot both see
  /// the same quantity; taps on an item that is already closed are ignored.
  Future<void> consumeOne(int itemId) {
    return db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      if (item.status != 'active') return;
      if (item.quantity > 1) {
        await (db.update(
          db.pantryItems,
        )..where((tbl) => tbl.id.equals(itemId))).write(PantryItemsCompanion(quantity: Value(item.quantity - 1)));
        await _recordEvent(itemId, 'used');
      } else {
        await markFinished(itemId);
      }
    });
  }

  Future<void> markFinished(int itemId) => _close(itemId, status: 'used', eventType: 'finished');

  Future<void> markDiscarded(int itemId) => _close(itemId, status: 'discarded', eventType: 'discarded');

  /// Closes an item and logs why, atomically: an item is never closed without
  /// its history entry, nor the other way round.
  Future<void> _close(int itemId, {required String status, required String eventType}) {
    return db.transaction(() async {
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(status: Value(status), closedAt: Value(clock.now())),
      );
      await _recordEvent(itemId, eventType);
    });
  }

  Future<void> _recordEvent(int itemId, String type) {
    return db
        .into(db.consumptionEvents)
        .insert(ConsumptionEventsCompanion.insert(pantryItemId: itemId, type: type, amount: const Value(1)));
  }

  Future<void> softDeleteItem(int itemId) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(status: const Value('deleted'), closedAt: Value(clock.now())),
    );
  }

  Future<void> bulkSoftDelete(List<int> itemIds) async {
    if (itemIds.isEmpty) return;
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.isIn(itemIds))).write(
      PantryItemsCompanion(status: const Value('deleted'), closedAt: Value(clock.now())),
    );
  }

  /// Restores an item after "Usei 1", "Acabou", "Joguei fora" or "Remover".
  ///
  /// Set [removeLastEvent] when undoing an action that recorded a consumption
  /// event (used / finished / discarded), so the history does not count an
  /// action the user took back.
  Future<void> undoStatus(int itemId, {int? previousQuantity, bool removeLastEvent = false}) async {
    await db.transaction(() async {
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          status: const Value('active'),
          closedAt: const Value(null),
          quantity: previousQuantity != null ? Value(previousQuantity) : const Value.absent(),
        ),
      );
      if (removeLastEvent) {
        final last =
            await (db.select(db.consumptionEvents)
                  ..where((tbl) => tbl.pantryItemId.equals(itemId))
                  ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)])
                  ..limit(1))
                .getSingleOrNull();
        if (last != null) {
          await (db.delete(db.consumptionEvents)..where((tbl) => tbl.id.equals(last.id))).go();
        }
      }
    });
  }

  Future<void> bulkUndoStatus(List<int> itemIds) async {
    if (itemIds.isEmpty) return;
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.isIn(itemIds))).write(
      const PantryItemsCompanion(status: Value('active'), closedAt: Value(null)),
    );
  }

  Future<void> updateFullness(int itemId, int fullnessPercent) async {
    if (fullnessPercent <= 0) {
      await markFinished(itemId);
      return;
    }

    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final isFirstOpening = item.openedAt == null && fullnessPercent < 100;

      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          fullnessPercent: Value(fullnessPercent),
          openedAt: isFirstOpening ? Value(clock.now()) : const Value.absent(),
        ),
      );
    });
  }

  Future<void> updateLocation(int itemId, String location) async {
    await (db.update(
      db.pantryItems,
    )..where((tbl) => tbl.id.equals(itemId))).write(PantryItemsCompanion(location: Value(location)));
  }

  Future<void> updateQuantity(int itemId, int quantity) async {
    if (quantity <= 0) {
      await markFinished(itemId);
      return;
    }
    await (db.update(
      db.pantryItems,
    )..where((tbl) => tbl.id.equals(itemId))).write(PantryItemsCompanion(quantity: Value(quantity)));
  }

  Future<void> updateProductPhoto(int productId, String? photoPath) async {
    await (db.update(
      db.products,
    )..where((tbl) => tbl.id.equals(productId))).write(ProductsCompanion(photoPath: Value(photoPath)));
  }

  /// The category belongs to the product, so every batch of it moves to the
  /// new category (and later receipts reuse it, see [knownCategoriesByName]).
  Future<void> updateProductCategory(int productId, String categoryKey) async {
    await (db.update(
      db.products,
    )..where((tbl) => tbl.id.equals(productId))).write(ProductsCompanion(categoryKey: Value(categoryKey)));
  }

  Future<void> updateExpirationDate(int itemId, DateTime? expirationDate) async {
    await (db.update(
      db.pantryItems,
    )..where((tbl) => tbl.id.equals(itemId))).write(PantryItemsCompanion(expirationDate: Value(expirationDate)));
  }
}
