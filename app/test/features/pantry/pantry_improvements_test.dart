import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';

class _FakeClock implements Clock {
  final DateTime _now;
  _FakeClock(this._now);
  @override
  DateTime now() => _now;
}

Widget _wrap(Widget child, AppDatabase db, DateTime now, {double textScale = 1.0}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(_FakeClock(now)),
    ],
    child: MaterialApp(
      locale: const Locale('pt', 'BR'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('pt', 'BR')],
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: child,
    ),
  );
}

void main() {
  test('defaultPantryProvider loads saved default and updates activePantryProvider', () async {
    SharedPreferences.setMockInitialValues({'default_pantry_id': 'fam-123'});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    expect(container.read(defaultPantryProvider), 'personal');
    // Allow async _load() to complete.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(defaultPantryProvider), 'fam-123');
    expect(container.read(activePantryProvider), 'fam-123');

    await container.read(defaultPantryProvider.notifier).setDefaultPantry('personal');
    expect(container.read(defaultPantryProvider), 'personal');
    expect(container.read(activePantryProvider), 'personal');
  });

  test('alertPantriesProvider defaults to defaultPantry and filters eligible items', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final now = DateTime(2026, 6, 1);
    final p1 = await db.into(db.products).insert(
      ProductsCompanion.insert(name: 'Arroz Pessoal', categoryKey: const Value('grains')),
    );
    await db.into(db.pantryItems).insert(
      PantryItemsCompanion.insert(
        productId: p1,
        pantryId: const Value('personal'),
        expirationDate: Value(now.add(const Duration(days: 2))),
      ),
    );
    final p2 = await db.into(db.products).insert(
      ProductsCompanion.insert(
        name: 'Leite Família',
        pantryId: const Value('fam-1'),
        categoryKey: const Value('dairy'),
      ),
    );
    await db.into(db.pantryItems).insert(
      PantryItemsCompanion.insert(
        productId: p2,
        pantryId: const Value('fam-1'),
        expirationDate: Value(now.add(const Duration(days: 1))),
      ),
    );

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(_FakeClock(now)),
      ],
    );
    addTearDown(container.dispose);

    // Keep stream provider alive and wait for first emission + prefs load
    final sub = container.listen(allActivePantryItemsStreamProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(allActivePantryItemsStreamProvider.future);
    await Future<void>.delayed(Duration.zero);

    // Uncustomized: follows defaultPantry ('personal')
    expect(container.read(effectiveAlertPantriesProvider), {'personal'});
    expect(container.read(alertEligiblePantryItemsProvider).asData?.value.length, 1);
    expect(container.read(activeAlertsCountProvider), 1);

    // Changing defaultPantry updates effectiveAlertPantries when uncustomized
    await container.read(defaultPantryProvider.notifier).setDefaultPantry('fam-1');
    expect(container.read(effectiveAlertPantriesProvider), {'fam-1'});
    expect(container.read(alertEligiblePantryItemsProvider).asData?.value.first.product.name, 'Leite Família');

    // Enabling personal too -> both included
    await container.read(alertPantriesProvider.notifier).togglePantry('personal', true);
    expect(container.read(effectiveAlertPantriesProvider), {'fam-1', 'personal'});
    expect(container.read(activeAlertsCountProvider), 2);

    // Disabling all -> 0 alerts
    await container.read(alertPantriesProvider.notifier).togglePantry('fam-1', false);
    await container.read(alertPantriesProvider.notifier).togglePantry('personal', false);
    expect(container.read(effectiveAlertPantriesProvider), isEmpty);
    expect(container.read(activeAlertsCountProvider), 0);
  });

  testWidgets('grid view with 1.3x text scale and long name has no overflow', (tester) async {
    SharedPreferences.setMockInitialValues({'pantry_view_mode': 'grid'});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final now = DateTime(2026, 6, 1);
    final prodId = await db.into(db.products).insert(
      ProductsCompanion.insert(
        name: 'Leite Integral Longa Vida Supermercado Especial',
        categoryKey: const Value('dairy'),
        quantityLabel: const Value('1 L'),
      ),
    );
    await db.into(db.pantryItems).insert(
      PantryItemsCompanion.insert(
        productId: prodId,
        expirationDate: Value(DateTime(2026, 6, 20)),
        quantity: const Value(3),
      ),
    );

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(const PantryScreen(), db, now, textScale: 1.3));
    await tester.pumpAndSettle();

    expect(find.textContaining('Leite Integral'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('numbered pagination switches between pages without Carregar mais', (tester) async {
    SharedPreferences.setMockInitialValues({'pantry_view_mode': 'list'});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final now = DateTime(2026, 6, 1);
    for (int i = 1; i <= 25; i++) {
      final prodId = await db.into(db.products).insert(
        ProductsCompanion.insert(
          name: 'Produto Paginado ${i.toString().padLeft(2, '0')}',
          categoryKey: const Value('grains'),
        ),
      );
      await db.into(db.pantryItems).insert(
        PantryItemsCompanion.insert(
          productId: prodId,
          expirationDate: Value(now.add(Duration(days: 30 + i))),
        ),
      );
    }

    await tester.pumpWidget(_wrap(const PantryScreen(), db, now));
    await tester.pumpAndSettle();

    expect(find.textContaining('Carregar mais'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Página 1 de 2 • 25 itens'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Página 1 de 2 • 25 itens'), findsOneWidget);

    final page2Button = find.text('2').last;
    await tester.ensureVisible(page2Button);
    await tester.tap(page2Button);
    await tester.pumpAndSettle();

    expect(find.text('Produto Paginado 21'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Página 2 de 2 • 25 itens'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Página 2 de 2 • 25 itens'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  test('updateProductName trims, ignores empty, and enqueues family outbox', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());
    final repo = PantryRepository(db, clock: _FakeClock(DateTime(2026, 12, 9)));

    final itemId = await repo.addProductAndItem(
      pantryId: 'fam-1',
      name: 'Arroz Antigo',
      categoryKey: 'grains',
      quantity: 1,
    );
    final item = await (db.select(db.pantryItems)..where((t) => t.id.equals(itemId))).getSingle();

    await repo.updateProductName(item.productId, '   ');
    var prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();
    expect(prod.name, 'Arroz Antigo');

    await repo.updateProductName(item.productId, '  Arroz Novo  ');
    prod = await (db.select(db.products)..where((t) => t.id.equals(item.productId))).getSingle();
    expect(prod.name, 'Arroz Novo');

    final outbox = await db.select(db.syncOutbox).get();
    expect(outbox.any((e) => e.entityType == 'product' && e.payloadJson.contains('Arroz Novo')), isTrue);
  });

  test('recent sort orders grouped items newest-first by addedAt', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    var now = DateTime(2026, 12, 1, 10, 0);
    final repo = PantryRepository(db, clock: _FakeClock(now));
    await repo.addProductAndItem(name: 'Item Antigo', quantity: 1);

    final laterRepo = PantryRepository(db, clock: _FakeClock(now.add(const Duration(hours: 2))));
    await laterRepo.addProductAndItem(name: 'Item Novo', quantity: 1);

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        pantryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(scopedActivePantryItemsProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(scopedActivePantryItemsProvider.future);

    await container.read(pantrySortProvider.notifier).setSort('recent');
    final groups = container.read(groupedActivePantryItemsProvider).asData!.value;
    expect(groups.first.product.name, 'Item Novo');
    expect(groups.last.product.name, 'Item Antigo');
  });

  test('reuses existing product photo on re-add and saves receipt photoPath', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());
    final repo = PantryRepository(db, clock: _FakeClock(DateTime(2026, 12, 9)));

    // 1. Add product with a local photo in personal pantry
    await repo.addProductAndItem(
      pantryId: 'personal',
      name: 'Café Torrado',
      barcode: '7891000100103',
      photoPath: '/tmp/cafe.jpg',
      quantity: 1,
    );

    // 2. Re-add same product in a family pantry without specifying photoPath -> should reuse
    final famItemId = await repo.addProductAndItem(
      pantryId: 'fam-1',
      name: 'Café Torrado',
      barcode: '7891000100103',
      quantity: 1,
    );
    final famItem = await (db.select(db.pantryItems)..where((t) => t.id.equals(famItemId))).getSingle();
    final famProd = await (db.select(db.products)..where((t) => t.id.equals(famItem.productId))).getSingle();
    expect(famProd.photoPath, '/tmp/cafe.jpg');

    // 3. Receipt import saves NewPantryEntry.photoPath
    final receiptIds = await repo.addReceiptItems([
      const NewPantryEntry(
        name: 'Biscoito Caseiro',
        photoPath: '/tmp/biscoito.jpg',
        quantity: 2,
      ),
    ]);
    final recItem = await (db.select(db.pantryItems)..where((t) => t.id.equals(receiptIds.first))).getSingle();
    final recProd = await (db.select(db.products)..where((t) => t.id.equals(recItem.productId))).getSingle();
    expect(recProd.photoPath, '/tmp/biscoito.jpg');
  });
}
