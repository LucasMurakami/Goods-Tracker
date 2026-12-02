import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

void main() {
  Widget buildTestableScannerView({
    required VoidCallback onManualFallback,
    ScannerMode mode = ScannerMode.barcode,
  }) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ScannerView(
        mode: mode,
        onManualFallback: onManualFallback,
      ),
    );
  }

  testWidgets('ScannerView displays reassuring loading screen initially with manual fallback', (tester) async {
    bool manualFallbackCalled = false;

    await tester.pumpWidget(
      buildTestableScannerView(
        onManualFallback: () => manualFallbackCalled = true,
      ),
    );

    // Initial state: Camera is initializing, loading view is visible
    expect(find.byKey(const ValueKey('loading_view')), findsOneWidget);
    expect(find.text('Iniciando a câmera...'), findsOneWidget);
    expect(find.text('Aguarde um instante enquanto preparamos a lente para você.'), findsOneWidget);
    expect(find.text('Digitar manualmente'), findsOneWidget);

    // Tap manual fallback button while on the loading screen
    await tester.tap(find.text('Digitar manualmente'));
    expect(manualFallbackCalled, isTrue);
  });

  testWidgets('ScannerView shows updated reassuring message when camera initialization takes longer (>3.5s)', (tester) async {
    await tester.pumpWidget(
      buildTestableScannerView(
        onManualFallback: () {},
      ),
    );

    expect(find.text('Aguarde um instante enquanto preparamos a lente para você.'), findsOneWidget);

    // Advance 4 seconds (triggers _loadingTimer)
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('Ainda ajustando a câmera no aparelho... Quase pronto!'), findsOneWidget);
    expect(find.text('Digitar manualmente'), findsOneWidget);
  });

  testWidgets('ScannerView displays graceful error screen when initialization times out (14s)', (tester) async {
    bool manualFallbackCalled = false;

    await tester.pumpWidget(
      buildTestableScannerView(
        onManualFallback: () => manualFallbackCalled = true,
      ),
    );

    // Advance 15 seconds (triggers _initTimeoutTimer)
    await tester.pump(const Duration(seconds: 15));

    expect(find.byKey(const ValueKey('error_view')), findsOneWidget);
    expect(find.text('Câmera indisponível'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Digitar manualmente'), findsOneWidget);

    await tester.tap(find.text('Digitar manualmente'));
    expect(manualFallbackCalled, isTrue);
  });

  testWidgets('ScannerViewState resetScanner can be invoked via GlobalKey and cancels guidance timers on dispose', (tester) async {
    final key = GlobalKey<ScannerViewState>();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScannerView(
          key: key,
          onManualFallback: () {},
        ),
      ),
    );

    expect(key.currentState, isNotNull);
    // Should execute cleanly without errors
    key.currentState!.resetScanner();
    await tester.pump();
    expect(key.currentState, isNotNull);

    // Unmount widget to ensure dispose cleans up all timers without leaks
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 16));
  });

  testWidgets('ScannerView starts in CameraFlowState.idle when isActive is false', (tester) async {
    final key = GlobalKey<ScannerViewState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScannerView(
          key: key,
          isActive: false,
          onManualFallback: () {},
        ),
      ),
    );

    expect(key.currentState?.flowState, equals(CameraFlowState.idle));
  });

  testWidgets('ScannerView state machine transitions to idle on pauseScanner and re-initializes on resumeScanner', (tester) async {
    final key = GlobalKey<ScannerViewState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScannerView(
          key: key,
          isActive: true,
          onManualFallback: () {},
        ),
      ),
    );

    expect(key.currentState?.flowState, equals(CameraFlowState.initializing));

    await key.currentState!.pauseScanner();
    await tester.pump();
    expect(key.currentState?.flowState, equals(CameraFlowState.idle));

    unawaited(key.currentState!.resumeScanner());
    await tester.pump();
    expect(key.currentState?.flowState, equals(CameraFlowState.initializing));
  });
}


