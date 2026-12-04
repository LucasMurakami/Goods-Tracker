import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_item_detail_screen.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

void main() {
  late AppDatabase db;
  late PantryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PantryRepository(db);
  });

  tearDown(() => db.close());

  testWidgets('the item page lets the user fix a wrong category', (tester) async {
    // "Guaraná" guessed wrong as dairy; the user moves it to beverages.
    final itemId = await repo.addProductAndItem(name: 'Guaraná', categoryKey: 'dairy', quantity: 1);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(overrides: [pantryRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/pantry/item/$itemId',
      routes: [
        GoRoute(
          path: '/pantry',
          builder: (_, _) => const Scaffold(body: Text('Pantry Root')),
        ),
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

    final card = find.text('Laticínios e ovos').last;
    await tester.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(card);
    await tester.pumpAndSettle();

    final beverages = find.text('Bebidas').last;
    await tester.scrollUntilVisible(beverages, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(beverages);
    await tester.pumpAndSettle();

    final product = await db.select(db.products).getSingle();
    expect(product.categoryKey, 'beverages');
    expect(find.text('Bebidas'), findsWidgets);
    expect(find.text('Laticínios e ovos'), findsNothing);
  });
}
