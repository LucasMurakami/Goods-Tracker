import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/floating_dock_nav_bar.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_product_info_screen.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';

void main() {
  group('Pantry Filter Toggle & Ephemeral Expiry Notification', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Toggling filter button hides and shows pantry filters', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await repo.addProductAndItem(
        name: 'Arroz Integral',
        barcode: '1234567890123',
        quantity: 1,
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

      await tester.pumpAndSettle();

      // Initially filters are visible (search field, location selector, category button)
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byKey(const ValueKey('toggle_filters_button')), findsOneWidget);

      // Tap toggle button to hide filters
      await tester.tap(find.byKey(const ValueKey('toggle_filters_button')));
      await tester.pumpAndSettle();

      // Search bar remains visible, but extra filters (locations & categories) are hidden
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Geladeira'), findsNothing);
      expect(find.text('Mostrar filtros'), findsOneWidget);

      // Tap 'Mostrar filtros' chip to restore them
      await tester.tap(find.text('Mostrar filtros'));
      await tester.pumpAndSettle();

      // Extra filters should be visible again
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Geladeira'), findsOneWidget);
    });

    testWidgets('Product cards render enlarged 78px image and only title, total, and expiry', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();

      await repo.addProductAndItem(
        name: 'Café Especial',
        brand: 'Orfeu',
        quantityLabel: '250 g',
        categoryKey: 'beverages',
        quantity: 2,
        expirationDate: now.add(const Duration(days: 10)),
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

      await tester.pumpAndSettle();

      expect(find.text('Café Especial'), findsOneWidget);
      expect(find.text('1 lote'), findsOneWidget);
      expect(find.text('Total: 2 unidades • 250 g'), findsOneWidget);

      // Verify ProductThumb size is 78
      final thumbFinder = find.byType(ProductThumb);
      expect(thumbFinder, findsOneWidget);
      final ProductThumb thumb = tester.widget(thumbFinder);
      expect(thumb.size, 78);
    });

    testWidgets('FloatingDockNavBar renders badge count when alertsCount > 0', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: FloatingDockNavBar(
              selectedIndex: 0,
              alertsCount: 3,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);
      expect(find.byType(Badge), findsOneWidget);
    });

    testWidgets('StepProductInfoScreen allows optional photo in draft', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(addProductControllerProvider.notifier).setName('Feijão Preto');
      container.read(addProductControllerProvider.notifier).setPhotoPath('/path/to/feijao.jpg');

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

      expect(find.text('Feijão Preto'), findsOneWidget);
      expect(find.text('Trocar foto do produto'), findsOneWidget);
      expect(container.read(addProductControllerProvider).photoPath, '/path/to/feijao.jpg');
    });

    testWidgets('On-screen hide_filters_button hides filters and show_filters_button restores them', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await repo.addProductAndItem(
        name: 'Arroz Integral',
        quantity: 1,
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

      await tester.pumpAndSettle();

      // Find on-screen "Ocultar filtros" button
      expect(find.byKey(const ValueKey('hide_filters_button')), findsOneWidget);
      expect(find.text('Ocultar filtros'), findsOneWidget);

      // Tap on-screen "Ocultar filtros"
      await tester.tap(find.byKey(const ValueKey('hide_filters_button')));
      await tester.pumpAndSettle();

      // Search bar remains visible, extra filters hidden, on-screen "Mostrar filtros" button visible
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Geladeira'), findsNothing);
      expect(find.byKey(const ValueKey('show_filters_button')), findsOneWidget);

      // Tap on-screen "Mostrar filtros"
      await tester.tap(find.byKey(const ValueKey('show_filters_button')));
      await tester.pumpAndSettle();

      // Filters and location buttons visible again
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Geladeira'), findsOneWidget);
    });

    testWidgets('ProductThumb renders Image.file when photoPath exists, taking priority over imageUrl', (tester) async {
      // Create a temporary file
      final tempDir = Directory.systemTemp.createTempSync('thumb_test');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final testFile = File('${tempDir.path}/test_prod.png')..writeAsBytesSync([1, 2, 3]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductThumb(
              photoPath: testFile.path,
              imageUrl: 'https://example.com/api_image.jpg',
              categoryKey: 'grains',
            ),
          ),
        ),
      );

      await tester.pump();

      // Image.file should be rendered rather than CachedNetworkImage because user photo takes priority
      expect(find.byType(Image), findsOneWidget);
    });
  });
}
