import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';

/// In grid mode a product with several purchases opens a bottom sheet listing
/// them. That sheet must follow the database: a purchase removed from inside
/// it has to disappear from it, not linger until the sheet is reopened.
void main() {
  late AppDatabase db;
  late PantryRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({'pantry_view_mode': 'grid'});
    db = AppDatabase(NativeDatabase.memory());
    repo = PantryRepository(db);
  });

  tearDown(() => db.close());

  Future<void> addBatch(int quantity, int daysFromNow) => repo.addProductAndItem(
        barcode: '7890001112223',
        name: 'Leite Integral',
        categoryKey: 'dairy',
        quantity: quantity,
        expirationDate: DateTime.now().add(Duration(days: daysFromNow)),
        location: 'fridge',
      );

  Future<void> pumpPantry(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [pantryRepositoryProvider.overrideWithValue(repo)],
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
  }

  Future<void> removeFirstBatchFromSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Remover da despensa').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remover da despensa'));
    // Let the drift stream emit and the UI rebuild.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('removing a purchase updates the open grid sheet', (tester) async {
    await addBatch(1, 3);
    await addBatch(2, 10);
    await addBatch(3, 20);
    await pumpPantry(tester);

    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    expect(find.text('Compra 1'), findsOneWidget);
    expect(find.text('Compra 3'), findsOneWidget);

    await removeFirstBatchFromSheet(tester);

    expect(find.text('Compra 1'), findsOneWidget);
    expect(find.text('Compra 2'), findsOneWidget);
    expect(find.text('Compra 3'), findsNothing);
  });

  testWidgets('sheet closes once a single purchase is left', (tester) async {
    await addBatch(1, 3);
    await addBatch(2, 10);
    await pumpPantry(tester);

    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    expect(find.text('Compra 2'), findsOneWidget);

    await removeFirstBatchFromSheet(tester);

    expect(find.text('Compra 1'), findsNothing);
    expect(find.text('Compra 2'), findsNothing);
    expect(find.text('Leite Integral'), findsOneWidget);
  });
}
