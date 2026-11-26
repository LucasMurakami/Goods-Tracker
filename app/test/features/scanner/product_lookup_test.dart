import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/scanner/lookup/product_lookup_source.dart';

void main() {
  group('ProductLookup tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('UserCatalogSource returns existing product with last price history', () async {
      final userSource = UserCatalogSource(db);

      // Initially empty
      final emptyResult = await userSource.lookup('7891000100103');
      expect(emptyResult, isNull);

      // Insert product
      final prodId = await db.into(db.products).insert(
            ProductsCompanion.insert(
              barcode: const Value('7891000100103'),
              name: 'Leite Integral 1L',
              brand: const Value('Ninho'),
              categoryKey: const Value('dairy'),
              source: const Value('manual'),
            ),
          );

      // Insert two price records
      await db.into(db.priceRecords).insert(
            PriceRecordsCompanion.insert(
              productId: prodId,
              priceCents: 550,
              recordedAt: Value(DateTime(2026, 9, 10)),
            ),
          );
      await db.into(db.priceRecords).insert(
            PriceRecordsCompanion.insert(
              productId: prodId,
              priceCents: 620,
              recordedAt: Value(DateTime(2026, 10, 1)),
            ),
          );

      final result = await userSource.lookup('7891000100103');
      expect(result, isNotNull);
      expect(result!.name, 'Leite Integral 1L');
      expect(result.brand, 'Ninho');
      expect(result.categoryKey, 'dairy');
      expect(result.source, 'user');
      expect(result.lastPriceCents, 620);
      expect(result.lastPriceDate, DateTime(2026, 10, 1));
    });

    test('OpenFoodFactsSource parses product details and maps categories', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('7891000315507')) {
          final body = {
            'status': 1,
            'product': {
              'product_name_pt': 'Nescau 2.0',
              'product_name': 'Nescau',
              'brands': 'Nestlé',
              'quantity': '400 g',
              'categories_tags': ['en:beverages', 'en:cocoa-and-chocolate-powders'],
              'image_front_small_url': 'https://images.openfoodfacts.org/nescau.jpg'
            }
          };
          return http.Response(jsonEncode(body), 200);
        }
        return http.Response('{"status": 0}', 404);
      });

      final offSource = OpenFoodFactsSource(client: mockClient);

      final found = await offSource.lookup('7891000315507');
      expect(found, isNotNull);
      expect(found!.name, 'Nescau 2.0');
      expect(found.brand, 'Nestlé');
      expect(found.quantityLabel, '400 g');
      expect(found.categoryKey, 'beverages');
      expect(found.source, 'off');
      expect(found.imageUrl, 'https://images.openfoodfacts.org/nescau.jpg');

      final notFound = await offSource.lookup('0000000000000');
      expect(notFound, isNull);
    });

    test('OpenFoodFactsSource handles timeout and network errors gracefully', () async {
      final timeoutClient = MockClient((request) async {
        await Future.delayed(const Duration(milliseconds: 100));
        return http.Response('{}', 200);
      });

      final offSource = OpenFoodFactsSource(
        client: timeoutClient,
        timeout: const Duration(milliseconds: 20),
      );

      final result = await offSource.lookup('12345678');
      expect(result, isNull);
    });

    test('ProductLookupService cascade prioritizes user catalog over OFF', () async {
      // 1. Add product to DB
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              barcode: const Value('7891000000001'),
              name: 'Arroz Local',
              categoryKey: const Value('grains'),
            ),
          );

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {'product_name': 'Arroz da Nuvem'}
          }),
          200,
        );
      });

      final service = ProductLookupService(
        sources: [
          UserCatalogSource(db),
          OpenFoodFactsSource(client: mockClient),
        ],
      );

      // Should return user catalog first
      final userResult = await service.lookup('7891000000001');
      expect(userResult, isNotNull);
      expect(userResult!.name, 'Arroz Local');
      expect(userResult.source, 'user');

      // Unsaved barcode should fall back to OFF
      final offResult = await service.lookup('9999999999999');
      expect(offResult, isNotNull);
      expect(offResult!.name, 'Arroz da Nuvem');
      expect(offResult.source, 'off');
    });
  });
}
