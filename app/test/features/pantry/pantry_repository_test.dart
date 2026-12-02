import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';

void main() {
  late AppDatabase db;
  late PantryRepository repo;
  final fixedNow = DateTime(2026, 3, 10, 9, 30);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PantryRepository(db, clock: FixedClock(fixedNow));
  });

  tearDown(() => db.close());

  Future<int> addItem({int quantity = 1}) => repo.addProductAndItem(
        name: 'Arroz',
        quantity: quantity,
      );

  Future<PantryItem> item(int id) =>
      (db.select(db.pantryItems)..where((t) => t.id.equals(id))).getSingle();

  Future<List<String>> eventTypes(int id) async {
    final rows = await (db.select(db.consumptionEvents)
          ..where((t) => t.pantryItemId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return rows.map((e) => e.type).toList();
  }

  test('two quick "used one" taps on a 2-unit item finish it', () async {
    final id = await addItem(quantity: 2);

    await Future.wait([repo.consumeOne(id), repo.consumeOne(id)]);

    final after = await item(id);
    expect(after.status, 'used');
    expect(after.quantity, 1);
    expect(await eventTypes(id), ['used', 'finished']);
  });

  test('closing an item stamps closedAt with the injected clock', () async {
    final finished = await addItem();
    final discarded = await addItem();
    final deleted = await addItem();

    await repo.markFinished(finished);
    await repo.markDiscarded(discarded);
    await repo.softDeleteItem(deleted);

    expect((await item(finished)).closedAt, fixedNow);
    expect((await item(discarded)).closedAt, fixedNow);
    expect((await item(deleted)).closedAt, fixedNow);
    expect(await eventTypes(finished), ['finished']);
    expect(await eventTypes(discarded), ['discarded']);
  });

  test('first partial use records openedAt from the clock, only once', () async {
    final id = await addItem();

    await repo.updateFullness(id, 50);
    expect((await item(id)).openedAt, fixedNow);

    final later = PantryRepository(db, clock: FixedClock(fixedNow.add(const Duration(days: 3))));
    await later.updateFullness(id, 25);
    final after = await item(id);
    expect(after.openedAt, fixedNow);
    expect(after.fullnessPercent, 25);
  });

  test('undo of "finished" restores the item and drops its event', () async {
    final id = await addItem();
    await repo.markFinished(id);

    await repo.undoStatus(id, removeLastEvent: true);

    final after = await item(id);
    expect(after.status, 'active');
    expect(after.closedAt, isNull);
    expect(await eventTypes(id), isEmpty);
  });
}
