import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:dispensa_livre/app/app.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('DispensaLivreApp smoke test renders navigation and pantry title', (WidgetTester tester) async {
    // Override with in-memory database to avoid disk I/O in tests
    final inMemoryDb = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(inMemoryDb),
        ],
        child: const DispensaLivreApp(),
      ),
    );

    // Pump frames to let streams and routes resolve
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Minha Despensa'), findsWidgets);
    expect(find.text('Adicionar'), findsOneWidget);
    expect(find.text('Avisos'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
