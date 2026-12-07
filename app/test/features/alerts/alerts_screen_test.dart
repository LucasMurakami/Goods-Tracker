import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/alerts/presentation/alerts_screen.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

void main() {
  group('AlertsScreen Tests', () {
    testWidgets('renders empty state when there are no alerts', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allActivePantryItemsStreamProvider.overrideWith((ref) => Stream.value(<PantryItemWithProduct>[])),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlertsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Nenhum aviso agora'), findsOneWidget);
    });

    testWidgets('renders alerts and does not overflow on narrow physical screens (w <= 158)', (tester) async {
      // Set a narrow screen size (320x640)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fixedDate = DateTime(2026, 10, 8, 12, 0);

      final expiredItem = PantryItemWithProduct(
        item: PantryItem(
          id: 1,
          productId: 10,
          pantryId: 'personal',
          syncId: 'test-item-1',
          updatedAt: fixedDate,
          quantity: 5,
          fullnessPercent: 100,
          expirationDate: fixedDate.subtract(const Duration(days: 3)),
          location: 'fridge',
          status: 'active',
          addedAt: fixedDate.subtract(const Duration(days: 10)),
        ),
        product: Product(
          id: 10,
          pantryId: 'personal',
          syncId: 'test-prod-10',
          updatedAt: DateTime(2026, 10, 1),
          barcode: '7891000200300',
          name: 'Queijo Minas Frescal Muito Longo',
          brand: 'Laticínios da Serra Nobre',
          categoryKey: 'dairy',
          source: 'manual',
          createdAt: DateTime(2026, 10, 1),
        ),
      );

      final urgentItem = PantryItemWithProduct(
        item: PantryItem(
          id: 2,
          productId: 20,
          pantryId: 'personal',
          syncId: 'test-item-2',
          updatedAt: fixedDate,
          quantity: 2,
          fullnessPercent: 100,
          expirationDate: fixedDate.add(const Duration(days: 1)),
          location: 'fridge',
          status: 'active',
          addedAt: fixedDate.subtract(const Duration(days: 5)),
        ),
        product: Product(
          id: 20,
          pantryId: 'personal',
          syncId: 'test-prod-20',
          updatedAt: DateTime(2026, 10, 1),
          barcode: '7891000200301',
          name: 'Iogurte Natural Integral 170g',
          brand: 'Nestlé Especialidades',
          categoryKey: 'dairy',
          source: 'manual',
          createdAt: DateTime(2026, 10, 1),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allActivePantryItemsStreamProvider.overrideWith((ref) => Stream.value([expiredItem, urgentItem])),
            clockProvider.overrideWithValue(FixedClock(fixedDate)),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlertsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify items and metrics are displayed
      expect(find.text('Queijo Minas Frescal Muito Longo'), findsOneWidget);
      expect(find.text('Iogurte Natural Integral 170g'), findsOneWidget);
      expect(find.text('Vencidos'), findsOneWidget);
      expect(find.text('Urgentes'), findsOneWidget);

      // Verify no RenderFlex overflow exception occurred
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping an expiring item in AlertsScreen routes to /pantry/item/:id', (tester) async {
      final fixedDate = DateTime(2026, 10, 8, 12, 0);
      final expiredItem = PantryItemWithProduct(
        item: PantryItem(
          id: 42,
          productId: 10,
          pantryId: 'personal',
          syncId: 'test-item-42',
          updatedAt: fixedDate,
          quantity: 1,
          fullnessPercent: 100,
          expirationDate: fixedDate.subtract(const Duration(days: 1)),
          location: 'pantry',
          status: 'active',
          addedAt: fixedDate.subtract(const Duration(days: 5)),
        ),
        product: Product(
          id: 10,
          pantryId: 'personal',
          syncId: 'test-prod-10b',
          updatedAt: DateTime(2026, 10, 1),
          barcode: '7891234567890',
          name: 'Iogurte Morango',
          brand: 'Danone',
          categoryKey: 'dairy',
          source: 'manual',
          createdAt: DateTime(2026, 10, 1),
        ),
      );

      String? navigatedLocation;
      final testRouter = GoRouter(
        initialLocation: '/alerts',
        routes: [
          GoRoute(
            path: '/alerts',
            builder: (context, state) => const AlertsScreen(),
          ),
          GoRoute(
            path: '/pantry/item/:id',
            builder: (context, state) {
              navigatedLocation = state.uri.toString();
              return Text('Item Detail: ${state.pathParameters['id']}');
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allActivePantryItemsStreamProvider.overrideWith((ref) => Stream.value([expiredItem])),
            clockProvider.overrideWithValue(FixedClock(fixedDate)),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: testRouter,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Iogurte Morango'), findsOneWidget);

      await tester.tap(find.text('Iogurte Morango'));
      await tester.pumpAndSettle();

      expect(navigatedLocation, equals('/pantry/item/42'));
      expect(find.text('Item Detail: 42'), findsOneWidget);
    });

    testWidgets('alerts and the tab badge ignore the pantry search/location filter', (tester) async {
      final fixedDate = DateTime(2026, 10, 8, 12, 0);
      final expiredMilk = PantryItemWithProduct(
        item: PantryItem(
          id: 7,
          productId: 70,
          pantryId: 'personal',
          syncId: 'test-item-7',
          updatedAt: fixedDate,
          quantity: 1,
          fullnessPercent: 100,
          expirationDate: fixedDate.subtract(const Duration(days: 2)),
          location: 'fridge',
          status: 'active',
          addedAt: fixedDate.subtract(const Duration(days: 9)),
        ),
        product: Product(
          id: 70,
          pantryId: 'personal',
          syncId: 'test-prod-70',
          updatedAt: DateTime(2026, 10, 1),
          name: 'Leite',
          categoryKey: 'dairy',
          source: 'manual',
          createdAt: DateTime(2026, 10, 1),
        ),
      );

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allActivePantryItemsStreamProvider.overrideWith((ref) => Stream.value([expiredMilk])),
            // The Minha Dispensa list is filtered down to nothing (e.g. a search).
            activePantryItemsProvider.overrideWithValue(const AsyncData(<PantryItemWithProduct>[])),
            clockProvider.overrideWithValue(FixedClock(fixedDate)),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedRef = ref;
                return const AlertsScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Leite'), findsOneWidget);
      expect(capturedRef.read(activeAlertsCountProvider), 1);
    });
  });
}
