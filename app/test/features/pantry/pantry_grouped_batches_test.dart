import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_product_info_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_expiry_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_details_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_done_screen.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/core/widgets/pantry_health_arc_gauge.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';

void main() {
  group('Grouped Pantry Products & Multi-Batch Registration', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('groupedActivePantryItemsProvider aggregates multiple batches of same product',
        (tester) async {
      final now = DateTime.now();

      // Register batch 1 of yogurt (expires in 2 days, 2 units)
      await repo.addProductAndItem(
        barcode: '7891000100100',
        name: 'Iogurte Natural',
        brand: 'Batavo',
        categoryKey: 'dairy',
        quantity: 2,
        expirationDate: now.add(const Duration(days: 2)),
        location: 'fridge',
      );

      // Register batch 2 of same yogurt (expires in 15 days, 3 units)
      await repo.addProductAndItem(
        barcode: '7891000100100',
        name: 'Iogurte Natural',
        brand: 'Batavo',
        categoryKey: 'dairy',
        quantity: 3,
        expirationDate: now.add(const Duration(days: 15)),
        location: 'fridge',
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
          child: Consumer(
            builder: (context, ref, _) {
              ref.watch(groupedActivePantryItemsProvider);
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final groups = container.read(groupedActivePantryItemsProvider).value;

      expect(groups, isNotNull);
      expect(groups!.length, 1);

      final yogurtGroup = groups.first;
      expect(yogurtGroup.product.name, 'Iogurte Natural');
      expect(yogurtGroup.isGroup, isTrue);
      expect(yogurtGroup.batchCount, 2);
      expect(yogurtGroup.totalQuantity, 5); // 2 + 3

      // Primary batch must be the soonest expiring (in 2 days)
      expect(yogurtGroup.primaryBatch.item.quantity, 2);
      expect(yogurtGroup.batches[1].item.quantity, 3);
    });

    testWidgets('PantryScreen displays grouped product with batch badge and expands on click',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();

      // Insert 2 batches for same product
      await repo.addProductAndItem(
        barcode: '7890001112223',
        name: 'Leite Integral',
        brand: 'Piracanjuba',
        quantityLabel: '1 L',
        categoryKey: 'dairy',
        quantity: 2,
        expirationDate: now.add(const Duration(days: 3)),
        location: 'fridge',
      );

      await repo.addProductAndItem(
        barcode: '7890001112223',
        name: 'Leite Integral',
        brand: 'Piracanjuba',
        quantityLabel: '1 L',
        categoryKey: 'dairy',
        quantity: 4,
        expirationDate: now.add(const Duration(days: 20)),
        location: 'pantry',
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

      // Wait for stream to load
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify PantryHealthArcGauge is removed and items show directly
      expect(find.byType(PantryHealthArcGauge), findsNothing);
      expect(find.text('Leite Integral'), findsOneWidget);
      expect(find.text('2 lotes'), findsOneWidget);
      expect(find.text('Total: 6 unidades • 1 L'), findsOneWidget);

      // Initially, individual batch sub-tiles are not expanded
      expect(find.text('Lote 1'), findsNothing);
      expect(find.text('Lote 2'), findsNothing);

      // Tap the grouped card to expand
      await tester.tap(find.text('Leite Integral'));
      await tester.pumpAndSettle();

      // Now the nested batch list is visible!
      expect(find.text('Lote 1'), findsOneWidget);
      expect(find.text('Lote 2'), findsOneWidget);
      expect(find.text('Lotes com validades diferentes (2):'), findsOneWidget);
      expect(find.text('Adicionar lote'), findsOneWidget);
    });

    test('AddProductController resetForNewBatch and loadFromProduct preserve product info', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(addProductControllerProvider.notifier);
      notifier.setName('Queijo Mussarela');
      notifier.setBrand('Scala');
      notifier.setBarcode('789333444555');
      notifier.setCategory('dairy');
      notifier.setExpirationDate(DateTime(2026, 12, 1));
      notifier.setQuantity(3);
      notifier.setPriceCents(1500);

      expect(container.read(addProductControllerProvider).name, 'Queijo Mussarela');
      expect(container.read(addProductControllerProvider).quantity, 3);
      expect(container.read(addProductControllerProvider).expirationDate, isNotNull);

      // Reset for next batch
      notifier.resetForNewBatch();

      final batchDraft = container.read(addProductControllerProvider);
      expect(batchDraft.name, 'Queijo Mussarela');
      expect(batchDraft.brand, 'Scala');
      expect(batchDraft.barcode, '789333444555');
      expect(batchDraft.categoryKey, 'dairy');
      // Batch-specific fields are reset:
      expect(batchDraft.quantity, 1);
      expect(batchDraft.expirationDate, isNull);
      expect(batchDraft.priceCents, isNull);
    });

    testWidgets(
        'StepExpiryScreen return button safely navigates to previous page as pagination when stack has nothing to pop',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/add/expiry',
        routes: [
          GoRoute(path: '/add', builder: (_, __) => const Scaffold(body: Text('Add Scanner Screen'))),
          GoRoute(path: '/add/info', builder: (_, __) => const Scaffold(body: Text('Product Info Screen'))),
          GoRoute(path: '/add/expiry', builder: (_, __) => const StepExpiryScreen()),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StepExpiryScreen), findsOneWidget);

      // Tap the back arrow button in the AppBar
      final backButton = find.byTooltip('Voltar');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Successfully redirected to previous step (/add) without throwing 'There is nothing to pop'
      expect(find.text('Add Scanner Screen'), findsOneWidget);
    });

    testWidgets(
        'StepDetailsScreen "Salvar e adicionar outra data" pops back to StepExpiryScreen with clean date state, and back pops to previous step',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/add/info',
        routes: [
          GoRoute(path: '/add/info', builder: (_, __) => const StepProductInfoScreen()),
          GoRoute(path: '/add/expiry', builder: (_, __) => const StepExpiryScreen()),
          GoRoute(path: '/add/details', builder: (_, __) => const StepDetailsScreen()),
          GoRoute(path: '/add/done', builder: (_, __) => const StepDoneScreen()),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer(
        overrides: [
          pantryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // Pre-populate product info in controller
      container.read(addProductControllerProvider.notifier).setName('Feijão Preto');
      container.read(addProductControllerProvider.notifier).setExpirationDate(DateTime(2026, 12, 1));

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

      // We are on StepProductInfoScreen. Click Confirm to go to Expiry
      await tester.tap(find.text('Sim, é esse'));
      await tester.pumpAndSettle();
      expect(find.byType(StepExpiryScreen), findsOneWidget);

      // Click Continue on Expiry to go to Details
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.byType(StepDetailsScreen), findsOneWidget);

      // On StepDetailsScreen, click "Salvar e adicionar outra data"
      final saveAnotherDateBtn = find.text('Salvar e adicionar outra data');
      expect(saveAnotherDateBtn, findsOneWidget);
      await tester.tap(saveAnotherDateBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byType(StepExpiryScreen), findsOneWidget);
      // The expiration date in controller should be reset to null for the new batch
      expect(container.read(addProductControllerProvider).expirationDate, isNull);

      // Click the back button on StepExpiryScreen
      final backButton = find.byTooltip('Voltar');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Goes back to the previous page: StepProductInfoScreen!
      expect(find.byType(StepProductInfoScreen), findsOneWidget);
    });
  });
}
