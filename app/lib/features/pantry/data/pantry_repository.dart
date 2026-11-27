import 'package:drift/drift.dart';
import 'package:dispensa_livre/core/db/database.dart';

class PantryItemWithProduct {
  final PantryItem item;
  final Product product;
  final Category? category;

  PantryItemWithProduct({
    required this.item,
    required this.product,
    this.category,
  });
}

class PantryRepository {
  final AppDatabase db;

  PantryRepository(this.db);

  Stream<List<PantryItemWithProduct>> watchActiveItems({
    String? locationFilter,
    String? categoryFilter,
  }) {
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
      OrderingTerm(
        expression: db.pantryItems.expirationDate.isNull(),
        mode: OrderingMode.asc,
      ),
      OrderingTerm(
        expression: db.pantryItems.expirationDate,
        mode: OrderingMode.asc,
      ),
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
  }) async {
    return db.transaction(() async {
      // 1. Check if product already exists by barcode
      Product? existing;
      if (barcode != null && barcode.isNotEmpty) {
        existing = await (db.select(db.products)..where((tbl) => tbl.barcode.equals(barcode))).getSingleOrNull();
      }

      int prodId;
      if (existing != null) {
        prodId = existing.id;
        if (photoPath != null && photoPath.isNotEmpty) {
          await (db.update(db.products)..where((tbl) => tbl.id.equals(prodId))).write(
            ProductsCompanion(photoPath: Value(photoPath)),
          );
        }
      } else {
        prodId = await db.into(db.products).insert(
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
      final itemId = await db.into(db.pantryItems).insert(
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
        await db.into(db.priceRecords).insert(
              PriceRecordsCompanion.insert(
                productId: prodId,
                priceCents: priceCents,
              ),
            );
      }

      return itemId;
    });
  }

  Future<void> consumeOne(int itemId) async {
    final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
    if (item.quantity > 1) {
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(quantity: Value(item.quantity - 1)),
      );
      await db.into(db.consumptionEvents).insert(
            ConsumptionEventsCompanion.insert(
              pantryItemId: itemId,
              type: 'used',
              amount: const Value(1),
            ),
          );
    } else {
      await markFinished(itemId);
    }
  }

  Future<void> markFinished(int itemId) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        status: const Value('used'),
        closedAt: Value(DateTime.now()),
      ),
    );
    await db.into(db.consumptionEvents).insert(
          ConsumptionEventsCompanion.insert(
            pantryItemId: itemId,
            type: 'finished',
            amount: const Value(1),
          ),
        );
  }

  Future<void> markDiscarded(int itemId) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        status: const Value('discarded'),
        closedAt: Value(DateTime.now()),
      ),
    );
    await db.into(db.consumptionEvents).insert(
          ConsumptionEventsCompanion.insert(
            pantryItemId: itemId,
            type: 'discarded',
            amount: const Value(1),
          ),
        );
  }

  Future<void> softDeleteItem(int itemId) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        status: const Value('deleted'),
        closedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> bulkSoftDelete(List<int> itemIds) async {
    if (itemIds.isEmpty) return;
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.isIn(itemIds))).write(
      PantryItemsCompanion(
        status: const Value('deleted'),
        closedAt: Value(DateTime.now()),
      ),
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
        final last = await (db.select(db.consumptionEvents)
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
      const PantryItemsCompanion(
        status: Value('active'),
        closedAt: Value(null),
      ),
    );
  }

  Future<void> updateFullness(int itemId, int fullnessPercent) async {
    if (fullnessPercent <= 0) {
      await markFinished(itemId);
      return;
    }

    final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
    final isFirstOpening = item.openedAt == null && fullnessPercent < 100;

    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        fullnessPercent: Value(fullnessPercent),
        openedAt: isFirstOpening ? Value(DateTime.now()) : const Value.absent(),
      ),
    );
  }

  Future<void> updateLocation(int itemId, String location) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        location: Value(location),
      ),
    );
  }

  Future<void> updateQuantity(int itemId, int quantity) async {
    if (quantity <= 0) {
      await markFinished(itemId);
      return;
    }
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        quantity: Value(quantity),
      ),
    );
  }

  Future<void> updateProductPhoto(int productId, String? photoPath) async {
    await (db.update(db.products)..where((tbl) => tbl.id.equals(productId))).write(
      ProductsCompanion(
        photoPath: Value(photoPath),
      ),
    );
  }

  Future<void> updateExpirationDate(int itemId, DateTime? expirationDate) async {
    await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
      PantryItemsCompanion(
        expirationDate: Value(expirationDate),
      ),
    );
  }
}
