import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:uuid/uuid.dart';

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
  final String? photoPath;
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
    this.photoPath,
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
  final void Function()? onFamilyMutation;

  PantryRepository(
    this.db, {
    this.clock = const SystemClock(),
    this.onFamilyMutation,
  });

  Stream<List<PantryItemWithProduct>> watchActiveItems({
    String? pantryId,
    String? locationFilter,
    String? categoryFilter,
  }) {
    final query = db.select(db.pantryItems).join([
      innerJoin(db.products, db.products.id.equalsExp(db.pantryItems.productId)),
      leftOuterJoin(db.categories, db.categories.key.equalsExp(db.products.categoryKey)),
    ]);

    query.where(db.pantryItems.status.equals('active') & db.pantryItems.deletedAt.isNull() & db.products.deletedAt.isNull());
    if (pantryId != null) {
      query.where(db.pantryItems.pantryId.equals(pantryId));
    }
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
    String pantryId = 'personal',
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
        pantryId: pantryId,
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
  Future<List<int>> addReceiptItems(List<NewPantryEntry> entries, {String pantryId = 'personal'}) {
    return db.transaction(() async {
      final ids = <int>[];
      for (final e in entries) {
        ids.add(
          await _insertProductAndItem(
            pantryId: pantryId,
            name: e.name,
            barcode: e.barcode,
            brand: e.brand,
            quantityLabel: e.quantityLabel,
            imageUrl: e.imageUrl,
            photoPath: e.photoPath,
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

  Future<Map<String, ({String? photoPath, String? imageUrl})>> knownPhotosByName(
    Iterable<String> names,
  ) async {
    final lowered = names.map((n) => n.trim().toLowerCase()).where((n) => n.isNotEmpty).toSet();
    if (lowered.isEmpty) return const {};

    final rows = await (db.select(db.products)
          ..where((t) => t.deletedAt.isNull() & t.name.lower().isIn(lowered))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();

    final map = <String, ({String? photoPath, String? imageUrl})>{};
    for (final row in rows) {
      final hasLocal = row.photoPath != null && row.photoPath!.trim().isNotEmpty;
      final hasRemote = row.imageUrl != null && row.imageUrl!.trim().isNotEmpty;
      if (!hasLocal && !hasRemote) continue;
      map.putIfAbsent(
        row.name.trim().toLowerCase(),
        () => (
          photoPath: hasLocal ? row.photoPath : null,
          imageUrl: hasRemote ? row.imageUrl : null,
        ),
      );
    }
    return map;
  }

  /// The category the user already gave each of these product names, so a
  /// product bought again (same receipt description) lands where they put it
  /// last time. Keys are lower-cased names; "other" is not worth repeating.
  Future<Map<String, String>> knownCategoriesByName(
    Iterable<String> names, {
    String pantryId = 'personal',
  }) async {
    final wanted = {for (final n in names) n.trim().toLowerCase()}..remove('');
    if (wanted.isEmpty) return const {};
    final rows =
        await (db.select(db.products)
              ..where(
                (t) =>
                    t.pantryId.equals(pantryId) &
                    t.deletedAt.isNull() &
                    t.name.lower().isIn(wanted) &
                    t.categoryKey.isNotNull(),
              )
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
    String pantryId = 'personal',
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
    final now = clock.now();
    final nowMs = now.millisecondsSinceEpoch;
    const uuid = Uuid();

    // 1. Check if product already exists by barcode (or by name, for receipts) within pantryId
    Product? existing;
    if (barcode != null && barcode.isNotEmpty) {
      existing = await (db.select(db.products)
            ..where(
              (tbl) =>
                  tbl.pantryId.equals(pantryId) &
                  tbl.barcode.equals(barcode),
            ))
          .getSingleOrNull();
    } else if (matchByName) {
      existing = await (db.select(db.products)
            ..where(
              (tbl) =>
                  tbl.pantryId.equals(pantryId) &
                  tbl.deletedAt.isNull() &
                  tbl.barcode.isNull() &
                  tbl.name.lower().equals(name.toLowerCase()),
            )
            ..limit(1))
          .getSingleOrNull();
    }

    int prodId;
    String prodSyncId;
    if (existing != null) {
      prodId = existing.id;
      prodSyncId = existing.syncId;
      final wasDeleted = existing.deletedAt != null;
      if (wasDeleted || (photoPath != null && photoPath.isNotEmpty)) {
        await (db.update(db.products)..where((tbl) => tbl.id.equals(prodId))).write(
          ProductsCompanion(
            deletedAt: wasDeleted ? const Value(null) : const Value.absent(),
            photoPath: (photoPath != null && photoPath.isNotEmpty) ? Value(photoPath) : const Value.absent(),
            updatedAt: Value(now),
          ),
        );
        if (wasDeleted && pantryId != 'personal') {
          final restoredProd = await (db.select(db.products)..where((t) => t.id.equals(prodId))).getSingle();
          await _enqueueOutbox(
            pantryId: pantryId,
            entityType: 'product',
            entitySyncId: prodSyncId,
            op: 'upsert',
            payload: _productToPayload(restoredProd),
            clientTs: nowMs,
          );
        } else if (photoPath != null && photoPath.isNotEmpty && pantryId != 'personal') {
          onFamilyMutation?.call();
        }
      }
    } else {
      var resolvedPhotoPath = (photoPath != null && photoPath.trim().isNotEmpty) ? photoPath : null;
      var resolvedImageUrl = (imageUrl != null && imageUrl.trim().isNotEmpty) ? imageUrl : null;
      if (resolvedPhotoPath == null && resolvedImageUrl == null) {
        final cleanBarcode = barcode?.trim();
        final candidates = await (db.select(db.products)
              ..where((tbl) {
                final byName = tbl.name.lower().equals(name.trim().toLowerCase());
                if (cleanBarcode != null && cleanBarcode.isNotEmpty) {
                  return tbl.deletedAt.isNull() & (tbl.barcode.equals(cleanBarcode) | byName);
                }
                return tbl.deletedAt.isNull() & byName;
              })
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])
              ..limit(5))
            .get();
        for (final c in candidates) {
          if (resolvedPhotoPath == null && c.photoPath != null && c.photoPath!.trim().isNotEmpty) {
            resolvedPhotoPath = c.photoPath;
          }
          if (resolvedImageUrl == null && c.imageUrl != null && c.imageUrl!.trim().isNotEmpty) {
            resolvedImageUrl = c.imageUrl;
          }
          if (resolvedPhotoPath != null && resolvedImageUrl != null) break;
        }
      }

      prodSyncId = uuid.v4();
      final prodFieldTs = _mergeFieldTs(
        null,
        ['name', 'barcode', 'brand', 'quantityLabel', 'imageUrl', 'categoryKey', 'source'],
        nowMs,
      );
      prodId = await db.into(db.products).insert(
            ProductsCompanion.insert(
              pantryId: Value(pantryId),
              syncId: Value(prodSyncId),
              name: name,
              barcode: Value(barcode),
              brand: Value(brand),
              quantityLabel: Value(quantityLabel),
              imageUrl: Value(resolvedImageUrl),
              photoPath: Value(resolvedPhotoPath),
              categoryKey: Value(categoryKey),
              source: Value(source),
              updatedAt: Value(now),
              fieldTsJson: Value(prodFieldTs),
            ),
          );
      if (pantryId != 'personal') {
        final createdProd = await (db.select(db.products)..where((t) => t.id.equals(prodId))).getSingle();
        await _enqueueOutbox(
          pantryId: pantryId,
          entityType: 'product',
          entitySyncId: prodSyncId,
          op: 'upsert',
          payload: _productToPayload(createdProd),
          clientTs: nowMs,
        );
      }
    }

    // 2. Insert pantry item
    final itemSyncId = uuid.v4();
    final itemFieldTs = _mergeFieldTs(
      null,
      ['quantity', 'priceCents', 'expirationDate', 'location', 'status', 'fullnessPercent'],
      nowMs,
    );
    final itemId = await db.into(db.pantryItems).insert(
          PantryItemsCompanion.insert(
            productId: prodId,
            pantryId: Value(pantryId),
            syncId: Value(itemSyncId),
            quantity: Value(quantity),
            priceCents: Value(priceCents),
            expirationDate: Value(expirationDate),
            location: Value(location),
            status: const Value('active'),
            updatedAt: Value(now),
            fieldTsJson: Value(itemFieldTs),
          ),
        );

    if (pantryId != 'personal') {
      final createdItem = await (db.select(db.pantryItems)..where((t) => t.id.equals(itemId))).getSingle();
      await _enqueueOutbox(
        pantryId: pantryId,
        entityType: 'pantry_item',
        entitySyncId: itemSyncId,
        op: 'upsert',
        payload: _itemToPayload(createdItem, prodSyncId),
        clientTs: nowMs,
      );
    }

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
        final now = clock.now();
        final nowMs = now.millisecondsSinceEpoch;
        final fieldTs = _mergeFieldTs(item.fieldTsJson, ['quantity'], nowMs);
        await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
          PantryItemsCompanion(
            quantity: Value(item.quantity - 1),
            updatedAt: Value(now),
            fieldTsJson: Value(fieldTs),
          ),
        );
        await _enqueueItemIfFamily(itemId, nowMs);
        await _recordEvent(itemId, 'used', pantryId: item.pantryId, itemSyncId: item.syncId);
      } else {
        await markFinished(itemId);
      }
    });
  }

  Future<void> markFinished(int itemId) => _close(itemId, status: 'used', eventType: 'finished');

  Future<void> markDiscarded(int itemId) => _close(itemId, status: 'discarded', eventType: 'discarded');

  Future<String?> _memberNameForPantry(String pantryId) async {
    if (pantryId == 'personal') return null;
    final pantry = await (db.select(db.pantries)..where((t) => t.id.equals(pantryId))).getSingleOrNull();
    return pantry?.memberName;
  }

  /// Closes an item and logs why, atomically: an item is never closed without
  /// its history entry, nor the other way round.
  Future<void> _close(int itemId, {required String status, required String eventType}) {
    return db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final memberName = await _memberNameForPantry(item.pantryId);
      final fieldTs = _mergeFieldTs(
        item.fieldTsJson,
        ['status', 'closedAt', if (memberName != null) 'updatedByName'],
        nowMs,
      );
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          status: Value(status),
          closedAt: Value(now),
          updatedByName: memberName != null ? Value(memberName) : const Value.absent(),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);
      await _recordEvent(itemId, eventType, pantryId: item.pantryId, itemSyncId: item.syncId);
    });
  }

  Future<void> _recordEvent(
    int itemId,
    String type, {
    required String pantryId,
    required String itemSyncId,
  }) async {
    final now = clock.now();
    final eventSyncId = const Uuid().v4();
    final eventId = await db.into(db.consumptionEvents).insert(
          ConsumptionEventsCompanion.insert(
            pantryItemId: itemId,
            type: type,
            amount: const Value(1),
            pantryId: Value(pantryId),
            syncId: Value(eventSyncId),
          ),
        );
    if (pantryId != 'personal') {
      final ev = await (db.select(db.consumptionEvents)..where((t) => t.id.equals(eventId))).getSingle();
      await _enqueueOutbox(
        pantryId: pantryId,
        entityType: 'consumption_event',
        entitySyncId: eventSyncId,
        op: 'upsert',
        payload: _eventToPayload(ev, itemSyncId),
        clientTs: now.millisecondsSinceEpoch,
      );
    }
  }

  Future<void> softDeleteItem(int itemId) async {
    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingleOrNull();
      if (item == null) return;
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final memberName = await _memberNameForPantry(item.pantryId);
      final fieldTs = _mergeFieldTs(
        item.fieldTsJson,
        ['status', 'closedAt', 'deletedAt', if (memberName != null) 'updatedByName'],
        nowMs,
      );
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          status: const Value('deleted'),
          closedAt: Value(now),
          deletedAt: Value(now),
          updatedByName: memberName != null ? Value(memberName) : const Value.absent(),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs, op: 'delete');
    });
  }

  Future<void> bulkSoftDelete(List<int> itemIds) async {
    if (itemIds.isEmpty) return;
    await db.transaction(() async {
      for (final id in itemIds) {
        await softDeleteItem(id);
      }
    });
  }

  /// Restores an item after "Usei 1", "Acabou", "Joguei fora" or "Remover".
  ///
  /// Set [removeLastEvent] when undoing an action that recorded a consumption
  /// event (used / finished / discarded), so the history does not count an
  /// action the user took back.
  Future<void> undoStatus(int itemId, {int? previousQuantity, bool removeLastEvent = false}) async {
    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fields = ['status', 'closedAt', 'deletedAt', if (previousQuantity != null) 'quantity'];
      final fieldTs = _mergeFieldTs(item.fieldTsJson, fields, nowMs);

      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          status: const Value('active'),
          closedAt: const Value(null),
          deletedAt: const Value(null),
          quantity: previousQuantity != null ? Value(previousQuantity) : const Value.absent(),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);

      if (removeLastEvent) {
        final last = await (db.select(db.consumptionEvents)
              ..where((tbl) => tbl.pantryItemId.equals(itemId) & tbl.deletedAt.isNull())
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)])
              ..limit(1))
            .getSingleOrNull();
        if (last != null) {
          if (item.pantryId != 'personal') {
            await (db.update(db.consumptionEvents)..where((tbl) => tbl.id.equals(last.id))).write(
              ConsumptionEventsCompanion(deletedAt: Value(now)),
            );
            final updatedEv = await (db.select(db.consumptionEvents)..where((t) => t.id.equals(last.id))).getSingle();
            await _enqueueOutbox(
              pantryId: item.pantryId,
              entityType: 'consumption_event',
              entitySyncId: updatedEv.syncId,
              op: 'delete',
              payload: _eventToPayload(updatedEv, item.syncId),
              clientTs: nowMs,
            );
          } else {
            await (db.delete(db.consumptionEvents)..where((tbl) => tbl.id.equals(last.id))).go();
          }
        }
      }
    });
  }

  Future<void> bulkUndoStatus(List<int> itemIds) async {
    if (itemIds.isEmpty) return;
    await db.transaction(() async {
      for (final id in itemIds) {
        await undoStatus(id);
      }
    });
  }

  Future<void> updateFullness(int itemId, int fullnessPercent) async {
    if (fullnessPercent <= 0) {
      await markFinished(itemId);
      return;
    }

    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final isFirstOpening = item.openedAt == null && fullnessPercent < 100;
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(
        item.fieldTsJson,
        ['fullnessPercent', if (isFirstOpening) 'openedAt'],
        nowMs,
      );

      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          fullnessPercent: Value(fullnessPercent),
          openedAt: isFirstOpening ? Value(now) : const Value.absent(),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);
    });
  }

  Future<void> updateLocation(int itemId, String location) async {
    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(item.fieldTsJson, ['location'], nowMs);
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          location: Value(location),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);
    });
  }

  Future<void> updateQuantity(int itemId, int quantity) async {
    if (quantity <= 0) {
      await markFinished(itemId);
      return;
    }
    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(item.fieldTsJson, ['quantity'], nowMs);
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          quantity: Value(quantity),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);
    });
  }

  Future<void> updateProductPhoto(int productId, String? photoPath) async {
    final prod = await (db.select(db.products)..where((t) => t.id.equals(productId))).getSingleOrNull();
    if (prod == null) return;
    await (db.update(db.products)..where((tbl) => tbl.id.equals(productId))).write(
      ProductsCompanion(
        photoPath: Value(photoPath),
        imageUrl: prod.pantryId != 'personal' ? const Value(null) : const Value.absent(),
        updatedAt: Value(clock.now()),
      ),
    );
    if (prod.pantryId != 'personal') {
      onFamilyMutation?.call();
    }
  }

  Future<void> updateProductName(int productId, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await db.transaction(() async {
      final prod = await (db.select(db.products)..where((tbl) => tbl.id.equals(productId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(prod.fieldTsJson, ['name'], nowMs);
      await (db.update(db.products)..where((tbl) => tbl.id.equals(productId))).write(
        ProductsCompanion(
          name: Value(trimmed),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      if (prod.pantryId != 'personal') {
        final updatedProd = await (db.select(db.products)..where((t) => t.id.equals(productId))).getSingle();
        await _enqueueOutbox(
          pantryId: prod.pantryId,
          entityType: 'product',
          entitySyncId: prod.syncId,
          op: 'upsert',
          payload: _productToPayload(updatedProd),
          clientTs: nowMs,
        );
      }
    });
  }

  /// The category belongs to the product, so every batch of it moves to the
  /// new category (and later receipts reuse it, see [knownCategoriesByName]).
  Future<void> updateProductCategory(int productId, String categoryKey) async {
    await db.transaction(() async {
      final prod = await (db.select(db.products)..where((tbl) => tbl.id.equals(productId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(prod.fieldTsJson, ['categoryKey'], nowMs);
      await (db.update(db.products)..where((tbl) => tbl.id.equals(productId))).write(
        ProductsCompanion(
          categoryKey: Value(categoryKey),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      if (prod.pantryId != 'personal') {
        final updatedProd = await (db.select(db.products)..where((t) => t.id.equals(productId))).getSingle();
        await _enqueueOutbox(
          pantryId: prod.pantryId,
          entityType: 'product',
          entitySyncId: prod.syncId,
          op: 'upsert',
          payload: _productToPayload(updatedProd),
          clientTs: nowMs,
        );
      }
    });
  }

  Future<void> updateExpirationDate(int itemId, DateTime? expirationDate) async {
    await db.transaction(() async {
      final item = await (db.select(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).getSingle();
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      final fieldTs = _mergeFieldTs(item.fieldTsJson, ['expirationDate'], nowMs);
      await (db.update(db.pantryItems)..where((tbl) => tbl.id.equals(itemId))).write(
        PantryItemsCompanion(
          expirationDate: Value(expirationDate),
          updatedAt: Value(now),
          fieldTsJson: Value(fieldTs),
        ),
      );
      await _enqueueItemIfFamily(itemId, nowMs);
    });
  }

  Future<void> transferItemsToFamily({
    required String familyId,
    required List<int> itemIds,
    required bool removeFromPersonal,
  }) async {
    if (itemIds.isEmpty) return;
    await db.transaction(() async {
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      const uuid = Uuid();

      for (final itemId in itemIds) {
        final item = await (db.select(db.pantryItems)..where((t) => t.id.equals(itemId))).getSingleOrNull();
        if (item == null || item.deletedAt != null) continue;
        final prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();

        // Upsert product in familyId (reusing by (familyId, barcode) or (familyId, name))
        Product? familyProd;
        if (prod.barcode != null && prod.barcode!.isNotEmpty) {
          familyProd = await (db.select(db.products)
                ..where(
                  (t) =>
                      t.pantryId.equals(familyId) &
                      t.barcode.equals(prod.barcode!),
                ))
              .getSingleOrNull();
        } else {
          familyProd = await (db.select(db.products)
                ..where(
                  (t) =>
                      t.pantryId.equals(familyId) &
                      t.deletedAt.isNull() &
                      t.barcode.isNull() &
                      t.name.lower().equals(prod.name.toLowerCase()),
                )
                ..limit(1))
              .getSingleOrNull();
        }

        int familyProdId;
        String familyProdSyncId;
        if (familyProd != null) {
          familyProdId = familyProd.id;
          familyProdSyncId = familyProd.syncId;
          final hasNewLocalPhoto = prod.photoPath != null &&
              prod.photoPath!.isNotEmpty &&
              familyProd.photoPath != prod.photoPath;
          final hasNewRemoteImage = prod.imageUrl != null &&
              prod.imageUrl!.isNotEmpty &&
              (familyProd.imageUrl == null || familyProd.imageUrl!.isEmpty);
          final wasDeleted = familyProd.deletedAt != null;

          if (wasDeleted || hasNewLocalPhoto || hasNewRemoteImage) {
            await (db.update(db.products)..where((t) => t.id.equals(familyProdId))).write(
              ProductsCompanion(
                deletedAt: wasDeleted ? const Value(null) : const Value.absent(),
                photoPath: hasNewLocalPhoto ? Value(prod.photoPath) : const Value.absent(),
                imageUrl: hasNewLocalPhoto
                    ? const Value(null)
                    : (hasNewRemoteImage ? Value(prod.imageUrl) : const Value.absent()),
                updatedAt: Value(now),
              ),
            );
            if (wasDeleted || hasNewRemoteImage) {
              final updatedProd =
                  await (db.select(db.products)..where((t) => t.id.equals(familyProdId))).getSingle();
              await _enqueueOutbox(
                pantryId: familyId,
                entityType: 'product',
                entitySyncId: familyProdSyncId,
                op: 'upsert',
                payload: _productToPayload(updatedProd),
                clientTs: nowMs,
              );
            }
          }
        } else {
          familyProdSyncId = uuid.v4();
          final prodFieldTs = _mergeFieldTs(
            null,
            ['name', 'barcode', 'brand', 'quantityLabel', 'imageUrl', 'categoryKey', 'source'],
            nowMs,
          );
          familyProdId = await db.into(db.products).insert(
                ProductsCompanion.insert(
                  pantryId: Value(familyId),
                  syncId: Value(familyProdSyncId),
                  name: prod.name,
                  barcode: Value(prod.barcode),
                  brand: Value(prod.brand),
                  quantityLabel: Value(prod.quantityLabel),
                  imageUrl: Value(prod.imageUrl),
                  photoPath: Value(prod.photoPath),
                  categoryKey: Value(prod.categoryKey),
                  source: Value(prod.source),
                  updatedAt: Value(now),
                  fieldTsJson: Value(prodFieldTs),
                ),
              );
          final createdProd = await (db.select(db.products)..where((t) => t.id.equals(familyProdId))).getSingle();
          await _enqueueOutbox(
            pantryId: familyId,
            entityType: 'product',
            entitySyncId: familyProdSyncId,
            op: 'upsert',
            payload: _productToPayload(createdProd),
            clientTs: nowMs,
          );
        }

        final newItemSyncId = uuid.v4();
        final itemFieldTs = _mergeFieldTs(
          null,
          ['quantity', 'priceCents', 'expirationDate', 'location', 'status', 'fullnessPercent'],
          nowMs,
        );
        final newItemId = await db.into(db.pantryItems).insert(
              PantryItemsCompanion.insert(
                productId: familyProdId,
                pantryId: Value(familyId),
                syncId: Value(newItemSyncId),
                quantity: Value(item.quantity),
                priceCents: Value(item.priceCents),
                expirationDate: Value(item.expirationDate),
                location: Value(item.location),
                status: Value(item.status),
                fullnessPercent: Value(item.fullnessPercent),
                openedAt: Value(item.openedAt),
                updatedAt: Value(now),
                fieldTsJson: Value(itemFieldTs),
              ),
            );
        final createdItem = await (db.select(db.pantryItems)..where((t) => t.id.equals(newItemId))).getSingle();
        await _enqueueOutbox(
          pantryId: familyId,
          entityType: 'pantry_item',
          entitySyncId: newItemSyncId,
          op: 'upsert',
          payload: _itemToPayload(createdItem, familyProdSyncId),
          clientTs: nowMs,
        );

        if (removeFromPersonal) {
          await (db.update(db.pantryItems)..where((t) => t.id.equals(itemId))).write(
            PantryItemsCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  Future<void> transferItemsToPersonal({
    required List<int> itemIds,
    required bool removeFromFamily,
  }) async {
    if (itemIds.isEmpty) return;
    await db.transaction(() async {
      final now = clock.now();
      final nowMs = now.millisecondsSinceEpoch;
      const uuid = Uuid();

      for (final itemId in itemIds) {
        final item = await (db.select(db.pantryItems)..where((t) => t.id.equals(itemId))).getSingleOrNull();
        if (item == null || item.deletedAt != null || item.pantryId == 'personal') continue;
        final prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();

        Product? personalProd;
        if (prod.barcode != null && prod.barcode!.isNotEmpty) {
          personalProd = await (db.select(db.products)
                ..where(
                  (t) =>
                      t.pantryId.equals('personal') &
                      t.barcode.equals(prod.barcode!),
                ))
              .getSingleOrNull();
        } else {
          personalProd = await (db.select(db.products)
                ..where(
                  (t) =>
                      t.pantryId.equals('personal') &
                      t.deletedAt.isNull() &
                      t.barcode.isNull() &
                      t.name.lower().equals(prod.name.toLowerCase()),
                )
                ..limit(1))
              .getSingleOrNull();
        }

        int personalProdId;
        if (personalProd != null) {
          personalProdId = personalProd.id;
          final hasNewPhoto = prod.photoPath != null &&
              prod.photoPath!.isNotEmpty &&
              personalProd.photoPath != prod.photoPath;
          final hasNewImg = prod.imageUrl != null &&
              prod.imageUrl!.isNotEmpty &&
              (personalProd.imageUrl == null || personalProd.imageUrl!.isEmpty);
          if (personalProd.deletedAt != null || hasNewPhoto || hasNewImg) {
            await (db.update(db.products)..where((t) => t.id.equals(personalProdId))).write(
              ProductsCompanion(
                deletedAt: personalProd.deletedAt != null ? const Value(null) : const Value.absent(),
                photoPath: hasNewPhoto ? Value(prod.photoPath) : const Value.absent(),
                imageUrl: hasNewImg ? Value(prod.imageUrl) : const Value.absent(),
                updatedAt: Value(now),
              ),
            );
          }
        } else {
          personalProdId = await db.into(db.products).insert(
                ProductsCompanion.insert(
                  pantryId: const Value('personal'),
                  syncId: Value(uuid.v4()),
                  name: prod.name,
                  barcode: Value(prod.barcode),
                  brand: Value(prod.brand),
                  quantityLabel: Value(prod.quantityLabel),
                  imageUrl: Value(prod.imageUrl),
                  photoPath: Value(prod.photoPath),
                  categoryKey: Value(prod.categoryKey),
                  source: Value(prod.source),
                  updatedAt: Value(now),
                ),
              );
        }

        await db.into(db.pantryItems).insert(
              PantryItemsCompanion.insert(
                productId: personalProdId,
                pantryId: const Value('personal'),
                syncId: Value(uuid.v4()),
                quantity: Value(item.quantity),
                priceCents: Value(item.priceCents),
                expirationDate: Value(item.expirationDate),
                location: Value(item.location),
                status: Value(item.status),
                fullnessPercent: Value(item.fullnessPercent),
                openedAt: Value(item.openedAt),
                updatedAt: Value(now),
              ),
            );

        if (removeFromFamily) {
          await softDeleteItem(itemId);
        }
      }
    });
  }

  Stream<List<PantryItemWithProduct>> watchRecentFamilyChanges(String familyId) {
    final query = db.select(db.pantryItems).join([
      innerJoin(db.products, db.products.id.equalsExp(db.pantryItems.productId)),
      leftOuterJoin(db.categories, db.categories.key.equalsExp(db.products.categoryKey)),
    ]);

    query.where(
      db.pantryItems.pantryId.equals(familyId) &
          (db.pantryItems.deletedAt.isNotNull() | db.pantryItems.status.equals('discarded')),
    );
    query.orderBy([OrderingTerm.desc(db.pantryItems.updatedAt)]);
    query.limit(20);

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

  Future<void> restoreDeletedItem(int itemId) async {
    await undoStatus(itemId);
  }

  Future<void> leaveFamilyLocal({required String familyId, required bool copyToPersonal}) async {
    await db.transaction(() async {
      if (copyToPersonal) {
        final activeFamilyItems = await (db.select(db.pantryItems)
              ..where(
                (t) =>
                    t.pantryId.equals(familyId) &
                    t.deletedAt.isNull() &
                    t.status.equals('active'),
              ))
            .get();

        for (final item in activeFamilyItems) {
          final prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();
          await _insertProductAndItem(
            pantryId: 'personal',
            name: prod.name,
            barcode: prod.barcode,
            brand: prod.brand,
            quantityLabel: prod.quantityLabel,
            imageUrl: prod.imageUrl,
            categoryKey: prod.categoryKey,
            source: prod.source,
            quantity: item.quantity,
            priceCents: item.priceCents,
            expirationDate: item.expirationDate,
            location: item.location,
            matchByName: true,
          );
        }
      }

      final familyProductIds = await (db.select(db.products)..where((t) => t.pantryId.equals(familyId)))
          .map((p) => p.id)
          .get();
      if (familyProductIds.isNotEmpty) {
        await (db.delete(db.priceRecords)..where((t) => t.productId.isIn(familyProductIds))).go();
      }
      await (db.delete(db.syncOutbox)..where((t) => t.pantryId.equals(familyId))).go();
      await (db.delete(db.consumptionEvents)..where((t) => t.pantryId.equals(familyId))).go();
      await (db.delete(db.pantryItems)..where((t) => t.pantryId.equals(familyId))).go();
      await (db.delete(db.products)..where((t) => t.pantryId.equals(familyId))).go();
      await (db.delete(db.pantries)..where((t) => t.id.equals(familyId))).go();
    });
  }

  String _mergeFieldTs(String? existingJson, List<String> fields, int tsMs) {
    final map = <String, dynamic>{};
    if (existingJson != null && existingJson.isNotEmpty) {
      try {
        map.addAll(jsonDecode(existingJson) as Map<String, dynamic>);
      } catch (_) {}
    }
    for (final f in fields) {
      map[f] = tsMs;
    }
    return jsonEncode(map);
  }

  Future<void> _enqueueItemIfFamily(int itemId, int clientTs, {String op = 'upsert'}) async {
    final item = await (db.select(db.pantryItems)..where((t) => t.id.equals(itemId))).getSingle();
    if (item.pantryId == 'personal') return;
    final prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();
    await _enqueueOutbox(
      pantryId: item.pantryId,
      entityType: 'pantry_item',
      entitySyncId: item.syncId,
      op: op,
      payload: _itemToPayload(item, prod.syncId),
      clientTs: clientTs,
    );
  }

  Future<void> _enqueueOutbox({
    required String pantryId,
    required String entityType,
    required String entitySyncId,
    required String op,
    required Map<String, dynamic> payload,
    required int clientTs,
  }) async {
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            pantryId: pantryId,
            entityType: entityType,
            entitySyncId: entitySyncId,
            op: op,
            payloadJson: jsonEncode(payload),
            clientTs: clientTs,
          ),
        );
    onFamilyMutation?.call();
  }

  Map<String, dynamic>? _decodeFieldTs(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  Map<String, dynamic> _productToPayload(Product p) => {
        'syncId': p.syncId,
        'barcode': p.barcode,
        'name': p.name,
        'brand': p.brand,
        'quantityLabel': p.quantityLabel,
        'imageUrl': p.imageUrl,
        'categoryKey': p.categoryKey,
        'source': p.source,
        'fieldTs': _decodeFieldTs(p.fieldTsJson),
        'deletedAt': p.deletedAt?.millisecondsSinceEpoch,
      };

  Map<String, dynamic> _itemToPayload(PantryItem item, String productSyncId) => {
        'syncId': item.syncId,
        'productSyncId': productSyncId,
        'quantity': item.quantity,
        'priceCents': item.priceCents,
        'expirationDate': item.expirationDate?.millisecondsSinceEpoch,
        'location': item.location,
        'status': item.status,
        'addedAt': item.addedAt.millisecondsSinceEpoch,
        'closedAt': item.closedAt?.millisecondsSinceEpoch,
        'fullnessPercent': item.fullnessPercent,
        'openedAt': item.openedAt?.millisecondsSinceEpoch,
        'updatedByName': item.updatedByName,
        'fieldTs': _decodeFieldTs(item.fieldTsJson),
        'deletedAt': item.deletedAt?.millisecondsSinceEpoch,
      };

  Map<String, dynamic> _eventToPayload(ConsumptionEvent e, String itemSyncId) => {
        'syncId': e.syncId,
        'pantryItemSyncId': itemSyncId,
        'type': e.type,
        'amount': e.amount,
        'recordedAt': e.recordedAt.millisecondsSinceEpoch,
        'deletedAt': e.deletedAt?.millisecondsSinceEpoch,
      };
}
