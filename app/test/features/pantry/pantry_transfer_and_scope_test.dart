import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedClock implements Clock {
  final DateTime _now;
  _FixedClock(this._now);

  @override
  DateTime now() => _now;
}

void main() {
  late AppDatabase db;
  late PantryRepository repo;
  late _FixedClock clock;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = _FixedClock(DateTime(2026, 5, 10, 12, 0));
    repo = PantryRepository(db, clock: clock);
  });

  tearDown(() async {
    await db.close();
  });

  test('scopes active items by pantryId and enqueues outbox only for family writes', () async {
    await repo.addProductAndItem(
      pantryId: 'personal',
      name: 'Arroz Pessoal',
      barcode: '111',
      quantity: 2,
    );
    await repo.addProductAndItem(
      pantryId: 'family-1',
      name: 'Feijão Família',
      barcode: '111', // same barcode allowed in another pantry
      quantity: 3,
    );

    final personal = await repo.watchActiveItems(pantryId: 'personal').first;
    final family = await repo.watchActiveItems(pantryId: 'family-1').first;
    final all = await repo.watchActiveItems().first;

    expect(personal.map((e) => e.product.name), ['Arroz Pessoal']);
    expect(family.map((e) => e.product.name), ['Feijão Família']);
    expect(all, hasLength(2));

    final outbox = await db.select(db.syncOutbox).get();
    expect(outbox, hasLength(2)); // 1 product + 1 pantry_item for family-1
    expect(outbox.every((e) => e.pantryId == 'family-1'), isTrue);
  });

  test('undoStatus soft-deletes consumption event for family and hard-deletes for personal', () async {
    final personalId = await repo.addProductAndItem(pantryId: 'personal', name: 'Café', quantity: 2);
    await repo.consumeOne(personalId);
    await repo.undoStatus(personalId, previousQuantity: 2, removeLastEvent: true);
    final personalEvents = await (db.select(db.consumptionEvents)..where((t) => t.pantryItemId.equals(personalId))).get();
    expect(personalEvents, isEmpty);

    final familyId = await repo.addProductAndItem(pantryId: 'family-1', name: 'Leite', quantity: 2);
    await repo.consumeOne(familyId);
    await repo.undoStatus(familyId, previousQuantity: 2, removeLastEvent: true);
    final familyEvents = await (db.select(db.consumptionEvents)..where((t) => t.pantryItemId.equals(familyId))).get();
    expect(familyEvents, hasLength(1));
    expect(familyEvents.first.deletedAt, isNotNull);
  });

  test('transferItemsToFamily copies or moves items and preserves photoPath for R2 upload', () async {
    final id1 = await repo.addProductAndItem(
      pantryId: 'personal',
      name: 'Açúcar',
      barcode: '222',
      photoPath: '/private/acucar.jpg',
      quantity: 1,
    );
    final id2 = await repo.addProductAndItem(
      pantryId: 'personal',
      name: 'Sal',
      barcode: '333',
      photoPath: '/private/sal.jpg',
      quantity: 2,
    );

    // Copy id1
    await repo.transferItemsToFamily(familyId: 'family-1', itemIds: [id1], removeFromPersonal: false);
    // Move id2
    await repo.transferItemsToFamily(familyId: 'family-1', itemIds: [id2], removeFromPersonal: true);

    final personal = await repo.watchActiveItems(pantryId: 'personal').first;
    final family = await repo.watchActiveItems(pantryId: 'family-1').first;

    expect(personal.map((e) => e.product.name), ['Açúcar']);
    expect(family.map((e) => e.product.name), unorderedEquals(['Açúcar', 'Sal']));
    expect(family.every((e) => e.product.photoPath != null), isTrue);
  });

  test('transferItemsToFamily copies photoPath when family product already exists without photo', () async {
    await repo.addProductAndItem(
      pantryId: 'fam-1',
      name: 'Churu',
      barcode: '777',
      quantity: 1,
    );
    final personalId = await repo.addProductAndItem(
      pantryId: 'personal',
      name: 'Churu',
      barcode: '777',
      photoPath: '/private/churu.jpg',
      quantity: 1,
    );

    await repo.transferItemsToFamily(
      familyId: 'fam-1',
      itemIds: [personalId],
      removeFromPersonal: false,
    );

    final family = await repo.watchActiveItems(pantryId: 'fam-1').first;
    expect(family.first.product.photoPath, '/private/churu.jpg');
  });

  test('transferItemsToPersonal copies or moves items back to personal and enqueues delete', () async {
    final famItem1 = await repo.addProductAndItem(
      pantryId: 'fam-1',
      name: 'Leite',
      barcode: '888',
      quantity: 2,
    );
    final famItem2 = await repo.addProductAndItem(
      pantryId: 'fam-1',
      name: 'Café',
      barcode: '999',
      quantity: 1,
    );

    await repo.transferItemsToPersonal(itemIds: [famItem1], removeFromFamily: false);
    await repo.transferItemsToPersonal(itemIds: [famItem2], removeFromFamily: true);

    final personal = await repo.watchActiveItems(pantryId: 'personal').first;
    final family = await repo.watchActiveItems(pantryId: 'fam-1').first;
    expect(personal.map((e) => e.product.name), unorderedEquals(['Leite', 'Café']));
    expect(family.map((e) => e.product.name), ['Leite']);

    final outboxDeletes = await (db.select(db.syncOutbox)..where((t) => t.op.equals('delete'))).get();
    expect(outboxDeletes.length, 1);
  });

  test('leaveFamilyLocal copies active items to personal when requested and cleans family data', () async {
    await db.into(db.pantries).insert(PantriesCompanion.insert(id: 'family-1', name: 'Casa'));
    await repo.addProductAndItem(pantryId: 'family-1', name: 'Macarrão', quantity: 2);

    await repo.leaveFamilyLocal(familyId: 'family-1', copyToPersonal: true);

    final personal = await repo.watchActiveItems(pantryId: 'personal').first;
    final family = await repo.watchActiveItems(pantryId: 'family-1').first;
    final pantries = await db.select(db.pantries).get();

    expect(personal.map((e) => e.product.name), ['Macarrão']);
    expect(family, isEmpty);
    expect(pantries.map((e) => e.id), ['personal']);
  });
}
