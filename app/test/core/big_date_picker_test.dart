import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';

/// "Today" for these tests: 15/06/2026.
final _today = DateTime(2026, 6, 15);

Future<DateTime> _pump(WidgetTester tester, DateTime start, Future<void> Function() act) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
            today: _today,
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
  // Month cells read "01".."12", day cells "1".."31", year cells "2026"…

  testWidgets('month then day: two taps give the date', (tester) async {
    final result = await _pump(tester, _today, () async {
      await tester.tap(find.text('09'));
      await tester.pump();
      await tester.tap(find.text('20'));
    });
    expect(result, DateTime(2026, 9, 20));
  });

  testWidgets('a month already past this year means next year', (tester) async {
    final result = await _pump(tester, _today, () async {
      await tester.tap(find.text('03'));
    });
    expect(result.year, 2027);
    expect(result.month, 3);
  });

  testWidgets('the current month stays in this year', (tester) async {
    final result = await _pump(tester, DateTime(2026, 9, 1), () async {
      await tester.tap(find.text('06'));
    });
    expect(result, DateTime(2026, 6, 1));
  });

  testWidgets('the year row corrects the guess', (tester) async {
    final result = await _pump(tester, DateTime(2027, 3, 10), () async {
      await tester.tap(find.text('2026'));
    });
    expect(result, DateTime(2026, 3, 10));
  });

  testWidgets('changing month keeps the day valid (31/01 → 28/02)', (tester) async {
    final result = await _pump(tester, DateTime(2027, 1, 31), () async {
      await tester.tap(find.text('02'));
    });
    expect(result, DateTime(2027, 2, 28));
  });

  testWidgets('the day grid only offers days that exist in the month', (tester) async {
    await _pump(tester, DateTime(2027, 2, 10), () async {});
    expect(find.text('28'), findsOneWidget);
    expect(find.text('29'), findsNothing);
  });

  testWidgets('every cell is at least 48dp tall', (tester) async {
    await _pump(tester, DateTime(2026, 6, 1), () async {});
    for (final label in ['01', '12', '1', '30', '2026']) {
      final size = tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
      expect(size.width, greaterThanOrEqualTo(44), reason: label);
    }
  });

  testWidgets('+ button opens scrollable year sheet starting after base years', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var value = _today;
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
              lastYear: 2040,
              today: _today,
              onChanged: (d) => setState(() => value = d),
            ),
          ),
        ),
      ),
    );

    final addYearBtn = find.bySemanticsLabel('Escolher outro ano');
    expect(addYearBtn, findsOneWidget);
    await tester.tap(addYearBtn);
    await tester.pumpAndSettle();

    expect(find.text('Anos a partir de 2031'), findsOneWidget);
    await tester.tap(find.text('2035'));
    await tester.pumpAndSettle();

    expect(value.year, 2035);
    expect(find.text('2035'), findsOneWidget);
  });

  group('ExpiryShortcuts', () {
    Future<(DateTime?, bool)> pumpShortcuts(WidgetTester tester, Future<void> Function() act) async {
      DateTime? date;
      var noExpiry = false;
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
              builder: (context, setState) => ExpiryShortcuts(
                today: _today,
                selectedDate: date,
                noExpiry: noExpiry,
                onDate: (d) => setState(() {
                  date = d;
                  noExpiry = false;
                }),
                onNoExpiry: (v) => setState(() => noExpiry = v),
              ),
            ),
          ),
        ),
      );
      await act();
      await tester.pumpAndSettle();
      return (date, noExpiry);
    }

    testWidgets('"+1 mês" gives the same day next month', (tester) async {
      final (date, _) = await pumpShortcuts(tester, () => tester.tap(find.bySemanticsLabel('+1 mês')));
      expect(date, DateTime(2026, 7, 15));
    });

    testWidgets('"Sem validade" toggles on and off', (tester) async {
      final (_, on) = await pumpShortcuts(
        tester,
        () => tester.tap(find.bySemanticsLabel('Este produto não tem data de validade')),
      );
      expect(on, isTrue);
      await tester.tap(find.bySemanticsLabel('Este produto não tem data de validade'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Este produto não tem data de validade')),
        isSemantics(isSelected: false),
      );
    });
  });
}
