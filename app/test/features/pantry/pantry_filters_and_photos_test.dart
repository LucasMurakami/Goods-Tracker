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
import 'package:dispensa_livre/features/pantry/presentation/widgets/pantry_home_widgets.dart';

void main() {
  group('Pantry Home Filters, Sections & Photos', () {
    late AppDatabase db;
    late PantryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PantryRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    Future<ProviderContainer> pumpPantry(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
      return container;
    }

    testWidgets('Location tiles are always visible and filter the list', (tester) async {
      await repo.addProductAndItem(name: 'Arroz Integral', quantity: 1, location: 'pantry');
      await repo.addProductAndItem(name: 'Queijo Minas', quantity: 1, location: 'fridge');

      await pumpPantry(tester);

      // Search and every storage location are visible without any toggle
      expect(find.byType(TextField), findsOneWidget);
      expect(find.descendant(of: find.byType(LocationTile), matching: find.text('Geladeira')), findsOneWidget);
      expect(find.text('Freezer'), findsOneWidget);
      expect(find.text('Arroz Integral'), findsOneWidget);
      expect(find.text('Queijo Minas'), findsOneWidget);

      await tester.tap(find.descendant(of: find.byType(LocationTile), matching: find.text('Geladeira')));
      await tester.pumpAndSettle();

      expect(find.text('Queijo Minas'), findsOneWidget);
      expect(find.text('Arroz Integral'), findsNothing);
    });

    testWidgets('Expired and urgent items are grouped under "Use primeiro"', (tester) async {
      final now = DateTime.now();
      await repo.addProductAndItem(
        name: 'Iogurte Vencido',
        categoryKey: 'dairy',
        quantity: 1,
        expirationDate: now.subtract(const Duration(days: 2)),
        location: 'fridge',
      );
      await repo.addProductAndItem(
        name: 'Arroz Integral',
        categoryKey: 'grains',
        quantity: 1,
        expirationDate: now.add(const Duration(days: 200)),
        location: 'pantry',
      );

      await pumpPantry(tester);

      expect(find.text('Use primeiro (1)'), findsOneWidget);
      expect(find.text('Restante da despensa (1)'), findsOneWidget);
      // Persistent status strip (no longer auto-dismissed)
      expect(find.text('1 vencido'), findsOneWidget);

      final useFirstY = tester.getTopLeft(find.text('Iogurte Vencido')).dy;
      final restY = tester.getTopLeft(find.text('Arroz Integral')).dy;
      expect(useFirstY, lessThan(restY));
    });

    testWidgets('"Selecionar" chip enters selection mode without long-press', (tester) async {
      await repo.addProductAndItem(name: 'Arroz Integral', quantity: 1, location: 'pantry');

      await pumpPantry(tester);

      await tester.tap(find.text('Selecionar'));
      await tester.pumpAndSettle();

      expect(find.text('Nenhum selecionado'), findsWidgets);
      await tester.tap(find.text('Arroz Integral'));
      await tester.pumpAndSettle();
      expect(find.text('1 selecionado'), findsWidgets);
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
      expect(find.text('1 lote'), findsNothing); // no "lote" jargon for a single purchase
      expect(find.text('2 unidades • 250 g'), findsOneWidget);

      // Verify ProductThumb size is 78
      final thumbFinder = find.byType(ProductThumb);
      expect(thumbFinder, findsOneWidget);
      final ProductThumb thumb = tester.widget(thumbFinder);
      expect(thumb.size, 78);
    });

    testWidgets('FloatingDockNavBar renders badge count when alertsCount > 0', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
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
