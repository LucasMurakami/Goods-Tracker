import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';

void main() {
  group('Pantry UX Features & Repository', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('adds product with quantityLabel (e.g. 250 ml, 500 g) and tracks fullness', () async {
      final itemId = await repo.addProductAndItem(
        name: 'Molho Shoyu Tradicional',
        brand: 'Sakura',
        quantityLabel: '250 ml',
        categoryKey: 'condiments',
        quantity: 1,
        location: 'pantry',
      );

      final items = await repo.watchActiveItems().first;
      expect(items.length, 1);
      final itemWithProd = items.first;
      expect(itemWithProd.product.name, 'Molho Shoyu Tradicional');
      expect(itemWithProd.product.quantityLabel, '250 ml');
      expect(itemWithProd.item.fullnessPercent, 100);
      expect(itemWithProd.item.openedAt, isNull);

      // Update fullness to 50% (Pela metade)
      await repo.updateFullness(itemId, 50);

      final updatedItems = await repo.watchActiveItems().first;
      expect(updatedItems.first.item.fullnessPercent, 50);
      expect(updatedItems.first.item.openedAt, isNotNull);

      // Move from pantry to fridge
      await repo.updateLocation(itemId, 'fridge');
      final movedItems = await repo.watchActiveItems(locationFilter: 'fridge').first;
      expect(movedItems.length, 1);
      expect(movedItems.first.item.location, 'fridge');
    });

    test('filters items by category correctly', () async {
      await repo.addProductAndItem(
        name: 'Molho Shoyu',
        categoryKey: 'condiments',
        quantity: 1,
      );
      await repo.addProductAndItem(
        name: 'Leite Integral',
        categoryKey: 'dairy',
        quantity: 2,
      );

      final condiments = await repo.watchActiveItems(categoryFilter: 'condiments').first;
      expect(condiments.length, 1);
      expect(condiments.first.product.name, 'Molho Shoyu');

      final dairy = await repo.watchActiveItems(categoryFilter: 'dairy').first;
      expect(dairy.length, 1);
      expect(dairy.first.product.name, 'Leite Integral');
    });

    test('softDeleteItem removes from active pantry without deleting database record', () async {
      final itemId = await repo.addProductAndItem(
        name: 'Arroz Branco',
        categoryKey: 'grains',
        quantity: 1,
      );

      // Active pantry has the item
      var activeItems = await repo.watchActiveItems().first;
      expect(activeItems.length, 1);

      // Perform soft delete
      await repo.softDeleteItem(itemId);

      // Active pantry is now empty
      activeItems = await repo.watchActiveItems().first;
      expect(activeItems.isEmpty, isTrue);

      // Verify the record STILL EXISTS in the database table (no hard delete)
      final allRows = await db.select(db.pantryItems).get();
      expect(allRows.length, 1);
      expect(allRows.first.id, itemId);
      expect(allRows.first.status, 'deleted');
      expect(allRows.first.closedAt, isNotNull);

      // Undo restores it to active
      await repo.undoStatus(itemId);
      activeItems = await repo.watchActiveItems().first;
      expect(activeItems.length, 1);
      expect(activeItems.first.item.status, 'active');
    });

    test('supports lavabo storage location and hygiene products filtering', () async {
      final itemId = await repo.addProductAndItem(
        name: 'Sabonete Líquido Lavanda',
        brand: 'Dove',
        categoryKey: 'hygiene',
        quantity: 3,
        location: 'lavabo',
      );

      final lavaboItems = await repo.watchActiveItems(locationFilter: 'lavabo').first;
      expect(lavaboItems.length, 1);
      expect(lavaboItems.first.product.name, 'Sabonete Líquido Lavanda');
      expect(lavaboItems.first.item.location, 'lavabo');

      final hygieneItems = await repo.watchActiveItems(categoryFilter: 'hygiene').first;
      expect(hygieneItems.length, 1);
      expect(hygieneItems.first.product.categoryKey, 'hygiene');

      // Update location from lavabo to pantry
      await repo.updateLocation(itemId, 'pantry');
      final updatedPantry = await repo.watchActiveItems(locationFilter: 'pantry').first;
      expect(updatedPantry.length, 1);
      expect(updatedPantry.first.item.location, 'pantry');

      final updatedLavabo = await repo.watchActiveItems(locationFilter: 'lavabo').first;
      expect(updatedLavabo.isEmpty, isTrue);
    });

    test('bulkSoftDelete removes multiple items and bulkUndoStatus restores them', () async {
      final id1 = await repo.addProductAndItem(name: 'Item 1', categoryKey: 'dairy', quantity: 1);
      final id2 = await repo.addProductAndItem(name: 'Item 2', categoryKey: 'meat', quantity: 1);
      final id3 = await repo.addProductAndItem(name: 'Item 3', categoryKey: 'produce', quantity: 1);

      var activeItems = await repo.watchActiveItems().first;
      expect(activeItems.length, 3);

      // Bulk soft delete item 1 and 2
      await repo.bulkSoftDelete([id1, id2]);

      activeItems = await repo.watchActiveItems().first;
      expect(activeItems.length, 1);
      expect(activeItems.first.item.id, id3);

      // Verify records still exist in database with 'deleted' status
      final allRows = await db.select(db.pantryItems).get();
      expect(allRows.length, 3);
      expect(allRows.firstWhere((r) => r.id == id1).status, 'deleted');
      expect(allRows.firstWhere((r) => r.id == id2).status, 'deleted');

      // Undo restores them back to active
      await repo.bulkUndoStatus([id1, id2]);
      activeItems = await repo.watchActiveItems().first;
      expect(activeItems.length, 3);
    });
  });
}

