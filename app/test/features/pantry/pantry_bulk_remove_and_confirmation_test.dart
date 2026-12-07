import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_item_detail_screen.dart';

void main() {
  group('Pantry Discard & Remove Confirmation Features', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Discard action shows confirmation dialog and cancels or confirms', (tester) async {
      final itemId = await repo.addProductAndItem(
        name: 'Iogurte Natural',
        brand: 'Vigor',
        categoryKey: 'dairy',
        quantity: 1,
      );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          pantryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final router = GoRouter(
        initialLocation: '/pantry/item/$itemId',
        routes: [
          GoRoute(path: '/pantry', builder: (_, _) => const Scaffold(body: Text('Pantry Root'))),
          GoRoute(
            path: '/pantry/item/:id',
            builder: (_, state) => PantryItemDetailScreen(itemId: int.parse(state.pathParameters['id']!)),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the "Joguei fora" action in the bottom bar
      final discardButton = find.text('Joguei fora');
      expect(discardButton, findsOneWidget);

      // Tap "Joguei fora"
      await tester.tap(discardButton);
      await tester.pumpAndSettle();

      // Confirmation dialog must appear
      expect(find.text('Jogou fora este produto?'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Sim, joguei fora'), findsOneWidget);

      // Cancel discard
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Dialog is dismissed and item remains active
      expect(find.text('Jogou fora este produto?'), findsNothing);
      var items = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(items.length, 1);
      expect(items.first.status, 'active');

      // Tap "Joguei fora" again and confirm
      await tester.tap(discardButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sim, joguei fora'));
      await tester.pump(const Duration(milliseconds: 500));

      // Item is marked discarded
      items = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(items.isEmpty, isTrue);

      final allDbRows = await db.select(db.pantryItems).get();
      expect(allDbRows.first.status, 'discarded');
    });

    testWidgets('Permanent remove action shows confirmation dialog and confirms', (tester) async {
      final itemId = await repo.addProductAndItem(
        name: 'Feijão Carioca',
        categoryKey: 'grains',
        quantity: 1,
      );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          pantryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final router = GoRouter(
        initialLocation: '/pantry/item/$itemId',
        routes: [
          GoRoute(path: '/pantry', builder: (_, _) => const Scaffold(body: Text('Pantry Root'))),
          GoRoute(
            path: '/pantry/item/:id',
            builder: (_, state) => PantryItemDetailScreen(itemId: int.parse(state.pathParameters['id']!)),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the "Cadastrei errado: apagar" button (scroll it into view)
      final removeButton = find.text('Cadastrei errado: apagar');
      await tester.scrollUntilVisible(removeButton, 200, scrollable: find.byType(Scrollable).first);
      expect(removeButton, findsOneWidget);

      await tester.tap(removeButton);
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Remover produto?'), findsOneWidget);

      // Confirm removal
      await tester.tap(find.text('Remover da despensa').last);
      await tester.pump(const Duration(milliseconds: 500));

      // Item soft-deleted
      final items = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(items.isEmpty, isTrue);
    });
  });

  group('Pantry Batch Removal & Bulk Selection Features', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Entering selection mode, selecting items, confirming bulk removal and undoing',
        (tester) async {
      await repo.addProductAndItem(
        name: 'Leite Desnatado',
        categoryKey: 'dairy',
        quantity: 2,
      );
      await repo.addProductAndItem(
        name: 'Arroz Branco',
        categoryKey: 'grains',
        quantity: 1,
      );
      await repo.addProductAndItem(
        name: 'Maçã Fuji',
        categoryKey: 'produce',
        quantity: 5,
      );

      final container = ProviderContainer(
        overrides: [
          pantryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PantryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially 3 items are present, normal AppBar without checklist icon shortcut
      expect(find.text('Minha Despensa'), findsOneWidget);
      expect(find.byIcon(Icons.checklist_rounded), findsNothing);

      // Long press an item card to enter bulk selection mode
      await tester.longPress(find.text('Arroz Branco'));
      await tester.pumpAndSettle();

      // Now in selection mode with 1 selected
      expect(find.text('1 selecionado'), findsWidgets);
      expect(find.text('Selecionar todos'), findsOneWidget);

      // Tap "Selecionar todos"
      await tester.tap(find.text('Selecionar todos'));
      await tester.pumpAndSettle();

      expect(find.text('3 selecionados'), findsWidgets);
      expect(find.text('Desmarcar todos'), findsOneWidget);

      // Deselect 1 item by tapping on it
      await tester.scrollUntilVisible(
        find.text('Maçã Fuji'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Maçã Fuji'));
      await tester.pumpAndSettle();

      expect(find.text('2 selecionados'), findsWidgets);

      // Tap "Remover (2)" button in bottom bar
      final removeButton = find.text('Remover (2)');
      expect(removeButton, findsOneWidget);
      await tester.tap(removeButton);
      await tester.pumpAndSettle();

      // Bulk confirmation dialog appears
      expect(find.text('Remover 2 produtos?'), findsOneWidget);
      expect(find.text('Sim, remover todos'), findsOneWidget);

      // Confirm bulk removal
      await tester.tap(find.text('Sim, remover todos'));
      await tester.pumpAndSettle();

      // Selection mode exited, remaining active item is Maçã Fuji
      expect(find.text('Minha Despensa'), findsOneWidget);
      var activeItems = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(activeItems.length, 1);

      // Undo snackbar is visible
      expect(find.text('2 produtos removidos da despensa'), findsOneWidget);
      expect(find.text('DESFAZER'), findsOneWidget);

      // Tap "Desfazer"
      await tester.tap(find.text('DESFAZER'));
      await tester.pump(const Duration(milliseconds: 500));

      // All 3 items are restored!
      activeItems = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(activeItems.length, 3);
    });

    testWidgets('Side-by-side batch removal button and per-batch delete icon in grouped card',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Add 2 batches of the same product
      await repo.addProductAndItem(
        barcode: '7891234567890',
        name: 'Leite Condensado',
        categoryKey: 'dairy',
        quantity: 2,
        expirationDate: DateTime.now().add(const Duration(days: 10)),
      );
      await repo.addProductAndItem(
        barcode: '7891234567890',
        name: 'Leite Condensado',
        categoryKey: 'dairy',
        quantity: 3,
        expirationDate: DateTime.now().add(const Duration(days: 30)),
      );

      final container = ProviderContainer(
        overrides: [
          pantryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PantryScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Grouped card is displayed
      expect(find.text('Leite Condensado'), findsOneWidget);
      expect(find.textContaining('2 validades'), findsOneWidget);

      // Expand grouped card
      await tester.tap(find.text('Leite Condensado'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Both batch tiles are visible
      expect(find.text('Compra 1'), findsOneWidget);
      expect(find.text('Compra 2'), findsOneWidget);

      // Both buttons are SIDE BY SIDE:
      expect(find.text('Adicionar compra'), findsOneWidget);
      expect(find.text('Remover compra'), findsOneWidget);

      // Tap "Remover compra"
      await tester.tap(find.text('Remover compra'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Batch removal bottom sheet appears!
      expect(find.text('Remover compras'), findsOneWidget);
      expect(find.text('Marque as compras que saem da despensa:'), findsOneWidget);

      // Select Compra 1 in the sheet
      await tester.tap(find.textContaining('Compra 1').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Remover (1)'), findsOneWidget);

      // Tap confirm button
      await tester.tap(find.text('Remover (1)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Confirmation dialog appears
      expect(find.text('Remover 1 compra?'), findsOneWidget);
      await tester.tap(find.text('Remover da despensa').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 1 batch remains in active items
      final activeItems = await (db.select(db.pantryItems)..where((t) => t.status.equals('active'))).get();
      expect(activeItems.length, 1);
      expect(activeItems.first.quantity, 3);
    });
  });
}
