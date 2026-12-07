import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

// Tables definition
class Categories extends Table {
  TextColumn get key => text()();
  IntColumn get attentionDays => integer()();
  IntColumn get urgentDays => integer()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get barcode => text().nullable()();
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  TextColumn get quantityLabel => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get categoryKey => text().nullable().references(Categories, #key)();
  TextColumn get source => text().withDefault(const Constant('manual'))(); // seed | off | manual
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get pantryId => text().withDefault(const Constant('personal'))();
  TextColumn get syncId => text().clientDefault(() => const Uuid().v4())();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get fieldTsJson => text().nullable()();
}

class PantryItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  IntColumn get priceCents => integer().nullable()();
  DateTimeColumn get expirationDate => dateTime().nullable()();
  TextColumn get location => text().withDefault(const Constant('pantry'))(); // pantry | fridge | freezer
  TextColumn get status => text().withDefault(const Constant('active'))(); // active | used | discarded
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get closedAt => dateTime().nullable()();
  IntColumn get fullnessPercent => integer().withDefault(const Constant(100))(); // 100, 75, 50, 25, 10, 0
  DateTimeColumn get openedAt => dateTime().nullable()();
  TextColumn get pantryId => text().withDefault(const Constant('personal'))();
  TextColumn get syncId => text().clientDefault(() => const Uuid().v4())();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get updatedByName => text().nullable()();
  TextColumn get fieldTsJson => text().nullable()();
}

class PriceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get priceCents => integer()();
  DateTimeColumn get recordedAt => dateTime().withDefault(currentDateAndTime)();
}

class ConsumptionEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pantryItemId => integer().references(PantryItems, #id)();
  TextColumn get type => text()(); // used | finished | discarded
  IntColumn get amount => integer().withDefault(const Constant(1))();
  DateTimeColumn get recordedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get pantryId => text().withDefault(const Constant('personal'))();
  TextColumn get syncId => text().clientDefault(() => const Uuid().v4())();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

class Pantries extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get memberId => text().nullable()();
  TextColumn get memberName => text().nullable()();
  TextColumn get sessionToken => text().nullable()();
  TextColumn get inviteCode => text().nullable()();
  DateTimeColumn get inviteExpiresAt => dateTime().nullable()();
  IntColumn get lastSyncCursor => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pantryId => text()();
  TextColumn get entityType => text()(); // product | pantry_item | consumption_event
  TextColumn get entitySyncId => text()();
  TextColumn get op => text()(); // upsert | delete
  TextColumn get payloadJson => text()();
  IntColumn get clientTs => integer()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  IntColumn get nextAttemptAt => integer().nullable()();
}

@DriftDatabase(tables: [
  Categories,
  Products,
  PantryItems,
  PriceRecords,
  ConsumptionEvents,
  Pantries,
  SyncOutbox,
])
class AppDatabase extends _$AppDatabase {
  final bool _isFileBacked;

  AppDatabase([QueryExecutor? e])
      : _isFileBacked = e == null,
        super(e ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_pantry_barcode '
          'ON products (pantry_id, barcode) WHERE barcode IS NOT NULL',
        );
        // Seed initial categories from single source of truth AppCategories
        await batch((b) {
          b.insertAll(
            categories,
            AppCategories.all.map(
              (c) => CategoriesCompanion.insert(
                key: c.key,
                attentionDays: c.attentionDays,
                urgentDays: c.urgentDays,
                sortOrder: c.sortOrder,
              ),
            ).toList(),
          );
          b.insert(
            pantries,
            PantriesCompanion.insert(id: 'personal', name: 'Pessoal'),
            mode: InsertMode.insertOrIgnore,
          );
        });
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(pantryItems, pantryItems.fullnessPercent);
          await m.addColumn(pantryItems, pantryItems.openedAt);
        }
        if (from < 3) {
          if (_isFileBacked) {
            await _backupV2Database();
          }
          const uuid = Uuid();
          await customStatement('PRAGMA foreign_keys = OFF');
          try {
            await transaction(() async {
              await customStatement('''
                CREATE TABLE products_v3 (
                  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                  barcode TEXT NULL,
                  name TEXT NOT NULL,
                  brand TEXT NULL,
                  quantity_label TEXT NULL,
                  image_url TEXT NULL,
                  photo_path TEXT NULL,
                  category_key TEXT NULL REFERENCES categories(key),
                  source TEXT NOT NULL DEFAULT 'manual',
                  created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER)),
                  pantry_id TEXT NOT NULL DEFAULT 'personal',
                  sync_id TEXT NOT NULL,
                  updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER)),
                  deleted_at INTEGER NULL,
                  field_ts_json TEXT NULL
                )
              ''');

              final existingProducts = await customSelect('SELECT * FROM products').get();
              for (final row in existingProducts) {
                final createdAt = row.data['created_at'] as int? ??
                    (DateTime.now().millisecondsSinceEpoch ~/ 1000);
                await customStatement(
                  'INSERT INTO products_v3 '
                  '(id, barcode, name, brand, quantity_label, image_url, photo_path, '
                  'category_key, source, created_at, pantry_id, sync_id, updated_at) '
                  'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
                  [
                    row.data['id'],
                    row.data['barcode'],
                    row.data['name'],
                    row.data['brand'],
                    row.data['quantity_label'],
                    row.data['image_url'],
                    row.data['photo_path'],
                    row.data['category_key'],
                    row.data['source'] ?? 'manual',
                    createdAt,
                    'personal',
                    uuid.v4(),
                    createdAt,
                  ],
                );
              }

              await customStatement('DROP TABLE products');
              await customStatement('ALTER TABLE products_v3 RENAME TO products');
              await customStatement(
                'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_pantry_barcode '
                'ON products (pantry_id, barcode) WHERE barcode IS NOT NULL',
              );

              // PantryItems v3 columns
              await m.addColumn(pantryItems, pantryItems.pantryId);
              await customStatement(
                "ALTER TABLE pantry_items ADD COLUMN sync_id TEXT NOT NULL DEFAULT ''",
              );
              await customStatement(
                'ALTER TABLE pantry_items ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
              );
              await m.addColumn(pantryItems, pantryItems.deletedAt);
              await m.addColumn(pantryItems, pantryItems.updatedByName);
              await m.addColumn(pantryItems, pantryItems.fieldTsJson);

              final existingItems = await customSelect('SELECT id, added_at FROM pantry_items').get();
              for (final row in existingItems) {
                final addedAt = row.data['added_at'] as int? ??
                    (DateTime.now().millisecondsSinceEpoch ~/ 1000);
                await customStatement(
                  'UPDATE pantry_items SET sync_id = ?, updated_at = ? WHERE id = ?',
                  [uuid.v4(), addedAt, row.data['id']],
                );
              }

              // ConsumptionEvents v3 columns
              await m.addColumn(consumptionEvents, consumptionEvents.pantryId);
              await customStatement(
                "ALTER TABLE consumption_events ADD COLUMN sync_id TEXT NOT NULL DEFAULT ''",
              );
              await m.addColumn(consumptionEvents, consumptionEvents.deletedAt);

              final existingEvents = await customSelect('SELECT id FROM consumption_events').get();
              for (final row in existingEvents) {
                await customStatement(
                  'UPDATE consumption_events SET sync_id = ? WHERE id = ?',
                  [uuid.v4(), row.data['id']],
                );
              }

              // New tables
              await m.createTable(pantries);
              await m.createTable(syncOutbox);

              await into(pantries).insert(
                PantriesCompanion.insert(id: 'personal', name: 'Pessoal'),
                mode: InsertMode.insertOrIgnore,
              );

              final fkErrors = await customSelect('PRAGMA foreign_key_check').get();
              if (fkErrors.isNotEmpty) {
                throw StateError('Foreign key check failed after v2->v3 migration: $fkErrors');
              }
            });
          } finally {
            await customStatement('PRAGMA foreign_keys = ON');
          }
        }
      },
      beforeOpen: (OpeningDetails details) async {
        if (_isFileBacked && details.versionNow >= 3) {
          await _deleteV2BackupIfExists();
        }
      },
    );
  }

  static Future<void> _backupV2Database() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dir.path, 'dispensa_livre.db'));
      if (await dbFile.exists()) {
        final backupFile = File(p.join(dir.path, 'dispensa_livre_v2_backup.db'));
        await dbFile.copy(backupFile.path);
      }
    } catch (_) {
      // Safely skip in test/unsupported environments.
    }
  }

  static Future<void> _deleteV2BackupIfExists() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final backupFile = File(p.join(dir.path, 'dispensa_livre_v2_backup.db'));
      if (await backupFile.exists()) {
        await backupFile.delete();
      }
    } catch (_) {
      // Safely skip in test/unsupported environments.
    }
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'dispensa_livre.db');
  }
}
