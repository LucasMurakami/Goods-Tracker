import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';

Future<DateTime> _pump(WidgetTester tester, DateTime start, Future<void> Function() act) async {
  var value = start;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => BigDatePicker(
            value: value,
            firstYear: 2025,
            lastYear: 2030,
            onChanged: (d) => setState(() => value = d),
          ),
        ),
      ),
    ),
  );
  await act();
  await tester.pumpAndSettle();
  return value;
}

void main() {
  testWidgets('month up past December carries into the next year', (tester) async {
    final result = await _pump(tester, DateTime(2026, 12, 15), () async {
      await tester.tap(find.byTooltip('Aumentar Mês'));
    });
    expect(result, DateTime(2027, 1, 15));
  });

  testWidgets('month down past January goes back one year', (tester) async {
    final result = await _pump(tester, DateTime(2027, 1, 10), () async {
      await tester.tap(find.byTooltip('Diminuir Mês'));
    });
    expect(result, DateTime(2026, 12, 10));
  });

  testWidgets('changing month keeps the day valid (31/01 → 28/02)', (tester) async {
    final result = await _pump(tester, DateTime(2027, 1, 31), () async {
      await tester.tap(find.byTooltip('Aumentar Mês'));
    });
    expect(result, DateTime(2027, 2, 28));
  });

  testWidgets('day wraps inside the month without changing month', (tester) async {
    final result = await _pump(tester, DateTime(2026, 4, 30), () async {
      await tester.tap(find.byTooltip('Aumentar Dia'));
    });
    expect(result, DateTime(2026, 4, 1));
  });

  testWidgets('year stays inside the allowed range', (tester) async {
    final result = await _pump(tester, DateTime(2030, 6, 1), () async {
      await tester.tap(find.byTooltip('Aumentar Ano'));
    });
    expect(result, DateTime(2030, 6, 1));
  });

  testWidgets('every arrow is at least 48dp tall', (tester) async {
    await _pump(tester, DateTime(2026, 6, 1), () async {});
    for (final tooltip in ['Aumentar Dia', 'Diminuir Dia', 'Aumentar Mês', 'Diminuir Ano']) {
      final size = tester.getSize(find.ancestor(of: find.byTooltip(tooltip), matching: find.byType(OutlinedButton)));
      expect(size.height, greaterThanOrEqualTo(48), reason: tooltip);
    }
  });
}
