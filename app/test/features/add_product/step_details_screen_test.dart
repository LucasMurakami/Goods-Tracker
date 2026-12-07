import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_details_screen.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

/// The size tile with [label] is the chosen one (red, outlined, bold).
bool _isChosen(WidgetTester tester, String label) =>
    tester.widget<SelectTile>(find.widgetWithText(SelectTile, label)).selected;

void main() {
  late AppDatabase db;
  late PantryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PantryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  GoRouter createTestRouter() {
    return GoRouter(
      initialLocation: '/details',
      routes: [
        GoRoute(path: '/details', builder: (context, state) => const StepDetailsScreen()),
        GoRoute(
          path: '/add/done',
          builder: (context, state) => const Scaffold(body: Text('Done Screen')),
        ),
      ],
    );
  }

  Widget buildTestableScreen({required ProviderContainer container, required GoRouter router}) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  }

  testWidgets('StepDetailsScreen displays major packaging units and switches presets', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        pantryRepositoryProvider.overrideWithValue(repo),
        familyPantriesStreamProvider.overrideWith((ref) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);
    container.read(addProductControllerProvider.notifier).setName('Item Teste');

    final router = createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestableScreen(container: container, router: router));
    await tester.pump();

    // Initially 'Nenhum' is selected
    expect(find.text('Unidade de medida'), findsOneWidget);
    expect(find.text('Nenhum'), findsOneWidget);
    expect(find.text('ML'), findsOneWidget);
    expect(find.text('Litro'), findsOneWidget);
    expect(find.text('Gramas'), findsOneWidget);
    expect(find.text('Quilogramas'), findsOneWidget);
    expect(find.text('Outros (inserir valor)'), findsOneWidget);

    // Initial message under Default unit:
    expect(find.text('Nenhum tamanho definido (o item será contado apenas por unidades).'), findsOneWidget);
    // General text field should NOT be present in Default unit:
    expect(find.text('Digite o tamanho ou medida da embalagem:'), findsNothing);

    // Tap 'ML'
    await tester.tap(find.text('ML'), warnIfMissed: false);
    await tester.pump();

    // ML presets are displayed, but NO text field
    expect(find.text('Tamanhos comuns (ML):'), findsOneWidget);
    expect(find.text('250 ml'), findsOneWidget);
    expect(find.text('500 ml'), findsOneWidget);
    expect(find.text('Digite o tamanho ou medida da embalagem:'), findsNothing);

    // Tap preset '500 ml'
    await tester.tap(find.text('500 ml'), warnIfMissed: false);
    await tester.pump();
    expect(_isChosen(tester, '500 ml'), isTrue);

    // Tap 'Litro'
    await tester.tap(find.text('Litro'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Tamanhos comuns (Litro):'), findsOneWidget);
    expect(find.text('1 L'), findsOneWidget);
    expect(find.text('2 L'), findsOneWidget);

    // Tap preset '1 L'
    await tester.tap(find.text('1 L'), warnIfMissed: false);
    await tester.pump();
    expect(_isChosen(tester, '1 L'), isTrue);

    // Tap 'Gramas'
    await tester.tap(find.text('Gramas'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Tamanhos comuns (Gramas):'), findsOneWidget);
    expect(find.text('200 g'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);

    // Tap 'Quilogramas'
    await tester.tap(find.text('Quilogramas'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Tamanhos comuns (Quilogramas):'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);
    expect(find.text('5 kg'), findsOneWidget);

    // Tap 'Outros (inserir valor)'
    await tester.tap(find.text('Outros (inserir valor)'), warnIfMissed: false);
    await tester.pump();

    // Only in 'Outros' the text field appears!
    expect(find.text('Digite o tamanho ou medida da embalagem:'), findsOneWidget);
    final textField = find.byType(TextField).first;
    await tester.enterText(textField, '6 latas');
    await tester.pump();
    expect(find.text('6 latas'), findsOneWidget);

    // Tap Save and verify database entry has '6 latas'
    await tester.tap(find.text('Salvar'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final products = await db.select(db.products).get();
    expect(products.length, 1);
    expect(products.first.quantityLabel, '6 latas');
  });

  testWidgets('StepDetailsScreen preselects unit and preset from existing draft', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        pantryRepositoryProvider.overrideWithValue(repo),
        familyPantriesStreamProvider.overrideWith((ref) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);

    // Setup draft with pre-existing '250 ml'
    container.read(addProductControllerProvider.notifier).setName('Leite');
    container.read(addProductControllerProvider.notifier).setQuantityLabel('250 ml');

    final router = createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestableScreen(container: container, router: router));
    await tester.pump();

    // Should have inferred ML and preselected '250 ml'
    expect(find.text('Tamanhos comuns (ML):'), findsOneWidget);
    expect(_isChosen(tester, '250 ml'), isTrue);
  });

  testWidgets('StepDetailsScreen displays all 4 location choices including Lavabo and saves to lavabo', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        pantryRepositoryProvider.overrideWithValue(repo),
        familyPantriesStreamProvider.overrideWith((ref) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);

    container.read(addProductControllerProvider.notifier).setName('Shampoo Anticaspa');

    final router = createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestableScreen(container: container, router: router));
    await tester.pump();

    // Verify all 4 locations are visible
    expect(find.text('Despensa'), findsOneWidget);
    expect(find.text('Geladeira'), findsOneWidget);
    expect(find.text('Freezer'), findsOneWidget);
    expect(find.text('Lavabo'), findsOneWidget);

    // Select Lavabo
    await tester.tap(find.text('Lavabo'), warnIfMissed: false);
    await tester.pump();

    // Tap Salvar
    await tester.tap(find.text('Salvar'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify saved to database with location 'lavabo'
    final items = await db.select(db.pantryItems).get();
    expect(items.length, 1);
    expect(items.first.location, 'lavabo');
  });
}
