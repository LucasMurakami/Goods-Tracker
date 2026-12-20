import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';

void main() {
  late AppDatabase db;
  late PantryRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    repo = PantryRepository(db);
  });

  tearDown(() => db.close());

  Future<ProviderContainer> pumpPantry(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [pantryRepositoryProvider.overrideWithValue(repo)]);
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

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('PantrySearch', () {
    PantryItemWithProduct item(String name, {String? brand, String? category}) => PantryItemWithProduct(
      item: PantryItem(
        id: 1,
        productId: 1,
        pantryId: 'personal',
        syncId: 'test-item-1',
        updatedAt: DateTime(2026),
        quantity: 1,
        location: 'pantry',
        status: 'active',
        fullnessPercent: 100,
        addedAt: DateTime(2026),
      ),
      product: Product(
        id: 1,
        pantryId: 'personal',
        syncId: 'test-product-1',
        updatedAt: DateTime(2026),
        name: name,
        brand: brand,
        categoryKey: category,
        source: 'manual',
        createdAt: DateTime(2026),
      ),
    );

    test('ignores accents and case', () {
      expect(PantrySearch('feijao').matches(item('Feijão Preto')), isTrue);
      expect(PantrySearch('FEIJÃO').matches(item('feijao carioca')), isTrue);
    });

    test('every word must match, in any field', () {
      expect(PantrySearch('leite italac').matches(item('Leite integral', brand: 'Italac')), isTrue);
      expect(PantrySearch('leite ninho').matches(item('Leite integral', brand: 'Italac')), isFalse);
    });

    test('does not match unrelated items via category keywords', () {
      expect(PantrySearch('chocolate').matches(item('Chocolate ao leite', category: 'snacks')), isTrue);
      expect(PantrySearch('chocolate').matches(item('Salgadinho', category: 'snacks')), isFalse);
      expect(PantrySearch('arroz').matches(item('Macarrão', category: 'grains')), isFalse);
    });
  });

  testWidgets('typing filters the list right away, accents optional', (tester) async {
    await repo.addProductAndItem(name: 'Arroz Integral', quantity: 1);
    await repo.addProductAndItem(name: 'Feijão Preto', quantity: 1);
    await repo.addProductAndItem(name: 'Leite', categoryKey: 'dairy', quantity: 1);
    await pumpPantry(tester);

    await search(tester, 'feijao');
    expect(find.text('Feijão Preto'), findsOneWidget);
    expect(find.text('Arroz Integral'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await search(tester, 'ar');
    expect(find.text('Arroz Integral'), findsOneWidget);
    expect(find.text('Leite'), findsNothing);

    await search(tester, '');
    expect(find.text('Leite'), findsOneWidget);
  });

  testWidgets('A–Z puts the whole list in alphabetical order', (tester) async {
    final now = DateTime.now();
    await repo.addProductAndItem(name: 'Zebra biscoito', quantity: 1, expirationDate: now.add(const Duration(days: 1)));
    await repo.addProductAndItem(name: 'Açúcar', quantity: 1, expirationDate: now.add(const Duration(days: 90)));
    await repo.addProductAndItem(name: 'Macarrão', quantity: 1);
    final container = await pumpPantry(tester);

    double y(String text) => tester.getTopLeft(find.text(text)).dy;

    // By expiry (default): soonest first.
    expect(y('Zebra biscoito') < y('Açúcar'), isTrue);

    await tester.tap(find.text('Ordem: validade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por nome: de A a Z'));
    await tester.pumpAndSettle();

    expect(container.read(pantrySortProvider), 'name');
    expect(find.text('Ordem: A–Z'), findsOneWidget);
    expect(find.textContaining('De A a Z'), findsOneWidget);
    expect(y('Açúcar') < y('Macarrão'), isTrue);
    expect(y('Macarrão') < y('Zebra biscoito'), isTrue);
  });

  testWidgets('no "Fez compras?" banner on the pantry', (tester) async {
    await repo.addProductAndItem(name: 'Leite', quantity: 1);
    await pumpPantry(tester);
    expect(find.text('Fez compras?'), findsNothing);
  });
}
