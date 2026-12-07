import 'dart:io';

import 'package:dispensa_livre/core/db/database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dispensa_v2_to_v3_');
    dbFile = File(p.join(tempDir.path, 'test_v2.db'));
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('migrates populated v2 database to v3 with 0% data loss and scoped barcode index', () async {
    // 1. Create a real v2 SQLite database and populate it
    final raw = sqlite.sqlite3.open(dbFile.path);
    raw.execute('PRAGMA user_version = 2;');
    raw.execute('''
      CREATE TABLE categories (
        key TEXT NOT NULL PRIMARY KEY,
        attention_days INTEGER NOT NULL,
        urgent_days INTEGER NOT NULL,
        sort_order INTEGER NOT NULL
      );
    ''');
    raw.execute('''
      CREATE TABLE products (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        barcode TEXT NULL UNIQUE,
        name TEXT NOT NULL,
        brand TEXT NULL,
        quantity_label TEXT NULL,
        image_url TEXT NULL,
        photo_path TEXT NULL,
        category_key TEXT NULL REFERENCES categories(key),
        source TEXT NOT NULL DEFAULT 'manual',
        created_at INTEGER NOT NULL DEFAULT 1700000000
      );
    ''');
    raw.execute('''
      CREATE TABLE pantry_items (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES products(id),
        quantity INTEGER NOT NULL DEFAULT 1,
        price_cents INTEGER NULL,
        expiration_date INTEGER NULL,
        location TEXT NOT NULL DEFAULT 'pantry',
        status TEXT NOT NULL DEFAULT 'active',
        added_at INTEGER NOT NULL DEFAULT 1700000000,
        closed_at INTEGER NULL,
        fullness_percent INTEGER NOT NULL DEFAULT 100,
        opened_at INTEGER NULL
      );
    ''');
    raw.execute('''
      CREATE TABLE price_records (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES products(id),
        price_cents INTEGER NOT NULL,
        recorded_at INTEGER NOT NULL DEFAULT 1700000000
      );
    ''');
    raw.execute('''
      CREATE TABLE consumption_events (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        pantry_item_id INTEGER NOT NULL REFERENCES pantry_items(id),
        type TEXT NOT NULL,
        amount INTEGER NOT NULL DEFAULT 1,
        recorded_at INTEGER NOT NULL DEFAULT 1700000000
      );
    ''');

    raw.execute("INSERT INTO categories (key, attention_days, urgent_days, sort_order) VALUES ('dairy', 5, 2, 1);");
    raw.execute('''
      INSERT INTO products (id, barcode, name, brand, photo_path, category_key, source, created_at)
      VALUES (42, '7891000100103', 'Leite Integral', 'Marca X', '/local/leite.jpg', 'dairy', 'off', 1700000100);
    ''');
    raw.execute('''
      INSERT INTO pantry_items (id, product_id, quantity, price_cents, location, status, added_at, fullness_percent)
      VALUES (100, 42, 3, 599, 'fridge', 'active', 1700000200, 75);
    ''');
    raw.execute('''
      INSERT INTO consumption_events (id, pantry_item_id, type, amount, recorded_at)
      VALUES (7, 100, 'used', 1, 1700000300);
    ''');
    raw.close();

    // 2. Open with AppDatabase (triggers onUpgrade from 2 -> 3)
    final db = AppDatabase(NativeDatabase(dbFile));
    addTearDown(db.close);

    final products = await db.select(db.products).get();
    expect(products, hasLength(1));
    expect(products.first.id, 42);
    expect(products.first.barcode, '7891000100103');
    expect(products.first.photoPath, '/local/leite.jpg');
    expect(products.first.pantryId, 'personal');
    expect(products.first.syncId, isNotEmpty);

    final items = await db.select(db.pantryItems).get();
    expect(items, hasLength(1));
    expect(items.first.id, 100);
    expect(items.first.productId, 42);
    expect(items.first.quantity, 3);
    expect(items.first.fullnessPercent, 75);
    expect(items.first.pantryId, 'personal');
    expect(items.first.syncId, isNotEmpty);

    final events = await db.select(db.consumptionEvents).get();
    expect(events, hasLength(1));
    expect(events.first.id, 7);
    expect(events.first.pantryId, 'personal');
    expect(events.first.syncId, isNotEmpty);

    final pantries = await db.select(db.pantries).get();
    expect(pantries.map((e) => e.id), contains('personal'));

    // 3. Same barcode is allowed in a different pantryId, but rejected in same pantryId
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            name: 'Leite Integral',
            barcode: const Value('7891000100103'),
            pantryId: const Value('family-1'),
          ),
        );

    expect(
      () => db.into(db.products).insert(
            ProductsCompanion.insert(
              name: 'Leite Duplicado',
              barcode: const Value('7891000100103'),
              pantryId: const Value('personal'),
            ),
          ),
      throwsA(anything),
    );
  });
}
