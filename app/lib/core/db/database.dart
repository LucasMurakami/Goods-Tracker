import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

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
  TextColumn get barcode => text().nullable().unique()();
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  TextColumn get quantityLabel => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get categoryKey => text().nullable().references(Categories, #key)();
  TextColumn get source => text().withDefault(const Constant('manual'))(); // seed | off | manual
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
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
}

@DriftDatabase(tables: [Categories, Products, PantryItems, PriceRecords, ConsumptionEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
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
        });
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(pantryItems, pantryItems.fullnessPercent);
          await m.addColumn(pantryItems, pantryItems.openedAt);
        }
      },
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'dispensa_livre.db');
  }
}
