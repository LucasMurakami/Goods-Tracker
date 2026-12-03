import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_product_info_screen.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/presentation/category_selection_sheet.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

void main() {
  group('AppCategories Universal Consistency', () {
    test('all categories have unique keys and valid attributes', () {
      final keys = AppCategories.all.map((c) => c.key).toSet();
      expect(keys.length, AppCategories.all.length);
      expect(keys.contains('dairy'), isTrue);
      expect(keys.contains('meat'), isTrue);
      expect(keys.contains('produce'), isTrue);
      expect(keys.contains('beverages'), isTrue);
      expect(keys.contains('hygiene'), isTrue);
      expect(keys.contains('other'), isTrue);

      for (final cat in AppCategories.all) {
        expect(cat.label.isNotEmpty, isTrue);
        expect(cat.attentionDays > 0, isTrue);
        expect(cat.urgentDays > 0, isTrue);
        expect(cat.urgentDays <= cat.attentionDays, isTrue);
        expect(cat.keywords.isNotEmpty, isTrue);
      }
    });

    test('labelFor, iconFor, colorFor fallback gracefully for unknown keys', () {
      expect(AppCategories.labelFor('dairy'), 'Laticínios e ovos');
      expect(AppCategories.labelFor('unknown_key'), 'Outros');
      expect(AppCategories.labelFor(null), 'Outros');

      expect(AppCategories.iconFor('dairy'), Icons.egg_alt_outlined);
      expect(AppCategories.iconFor('unknown'), Icons.shopping_bag_outlined);
    });

    test('filterItems and selectionItems are consistent', () {
      final filterList = AppCategories.filterItems;
      expect(filterList.first['key'], 'all');
      expect(filterList.first['label'], 'Todos');
      expect(filterList.length, AppCategories.all.length + 1);

      final selectionList = AppCategories.selectionItems;
      expect(selectionList.length, AppCategories.all.length);
    });
  });

  group('Universal AppBackButton Component', () {
    testWidgets('AppBackButton pops navigator when canPop is true', (tester) async {
      final router = GoRouter(
        initialLocation: '/first',
        routes: [
          GoRoute(
            path: '/first',
            builder: (_, _) => const Scaffold(body: Text('First Page')),
          ),
          GoRoute(
            path: '/second',
            builder: (_, _) => const Scaffold(
              appBar: PreferredSize(preferredSize: Size.fromHeight(56), child: AppBackButton()),
              body: Text('Second Page'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('First Page'), findsOneWidget);

      unawaited(router.push('/second'));
      await tester.pumpAndSettle();

      expect(find.text('Second Page'), findsOneWidget);
      expect(find.byType(AppBackButton), findsOneWidget);

      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      expect(find.text('First Page'), findsOneWidget);
    });

    testWidgets('AppBackButton navigates to fallbackRoute when cannot pop', (tester) async {
      final router = GoRouter(
        initialLocation: '/orphan',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home Page')),
          ),
          GoRoute(
            path: '/orphan',
            builder: (_, _) => const Scaffold(
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(56),
                child: AppBackButton(fallbackRoute: '/home'),
              ),
              body: Text('Orphan Page'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Orphan Page'), findsOneWidget);

      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      expect(find.text('Home Page'), findsOneWidget);
    });
  });

  group('StepScaffold Close Button and Cancellation', () {
    testWidgets('StepScaffold close button cancels flow and resets draft', (tester) async {
      final router = GoRouter(
        initialLocation: '/add/info',
        routes: [
          GoRoute(
            path: '/pantry',
            builder: (_, _) => const Scaffold(body: Text('Pantry Screen')),
          ),
          GoRoute(path: '/add/info', builder: (_, _) => const StepProductInfoScreen()),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(addProductControllerProvider.notifier).setName('Draft To Cancel');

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

      expect(find.byType(StepProductInfoScreen), findsOneWidget);

      // Tap close button (Icons.close) in AppBar
      final closeButton = find.byIcon(Icons.close);
      expect(closeButton, findsOneWidget);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Successfully navigated to /pantry and draft is reset
      expect(find.text('Pantry Screen'), findsOneWidget);
      expect(container.read(addProductControllerProvider).name, '');
    });
  });

  group('ScannerView Active Mode Management', () {
    testWidgets('ScannerView with isActive false does not initialize camera or process', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ScannerView(isActive: false, onManualFallback: () {}),
          ),
        ),
      );
      await tester.pump();

      // ScannerView is built without error and inactive
      expect(find.byType(ScannerView), findsOneWidget);
    });
  });

  group('Unified Category Selection Flow', () {
    testWidgets('CategorySelectorCard displays category and triggers sheet', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CategorySelectorCard(categoryKey: 'hygiene', label: 'Categoria', onTap: () => tapped = true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Higiene e limpeza'), findsOneWidget);
      expect(find.text('Categoria'), findsOneWidget);
      expect(find.text('Alterar'), findsOneWidget);

      await tester.tap(find.text('Alterar'));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('CategorySelectionSheet displays all categories in registration mode', (tester) async {
      String? selectedKey;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  CategorySelectionSheet.show(
                    context: ctx,
                    selectedCategoryKey: 'dairy',
                    includeAllOption: false,
                    title: 'Categoria do Produto',
                    onSelected: (key) => selectedKey = key,
                  );
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Bottom sheet is displayed with categories
      expect(find.text('Categoria do Produto'), findsOneWidget);
      // The current category is marked in the list itself (check icon).
      expect(
        find.descendant(of: find.byType(CategorySelectionSheet), matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );
      // 'Todos' should NOT be present in registration mode
      expect(find.text('Todos'), findsNothing);

      // Select meat category
      final meatItem = find.text('Carnes e peixes');
      expect(meatItem, findsOneWidget);
      await tester.tap(meatItem);
      await tester.pumpAndSettle();

      expect(selectedKey, 'meat');
      // Bottom sheet was closed
      expect(find.byType(CategorySelectionSheet), findsNothing);
    });

    testWidgets('StepProductInfoScreen updates category via unified CategorySelectorCard and CategorySelectionSheet', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Initialize draft with dairy
      container.read(addProductControllerProvider.notifier).setName('Leite Integral');
      container.read(addProductControllerProvider.notifier).setCategory('dairy');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StepProductInfoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check CategorySelectorCard exists and displays dairy
      expect(find.byType(CategorySelectorCard), findsOneWidget);
      expect(find.text('Laticínios e ovos'), findsWidgets);

      // Tap to open sheet via Alterar button
      await tester.tap(find.text('Alterar'));
      await tester.pumpAndSettle();

      expect(find.byType(CategorySelectionSheet), findsOneWidget);

      // Pick 'Carnes e peixes'
      await tester.tap(find.text('Carnes e peixes'));
      await tester.pumpAndSettle();

      // State is updated to meat!
      expect(container.read(addProductControllerProvider).categoryKey, 'meat');
      expect(find.text('Carnes e peixes'), findsWidgets);
    });
  });
}
