import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/scanner/lookup/product_lookup_source.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/features/scanner/presentation/barcode_scan_screen.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

void main() {
  testWidgets('BarcodeScanScreen renders ScannerView and handles draft reset listener', (tester) async {
    final container = ProviderContainer();

    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (context, state) => const BarcodeScanScreen(),
        ),
        GoRoute(
          path: '/add/info',
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.pop(),
              ),
            ),
            body: const Text('Add Info Screen'),
          ),
        ),
      ],
    );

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

    // Initial render
    expect(find.byType(BarcodeScanScreen), findsOneWidget);
    expect(find.byType(ScannerView), findsOneWidget);

    // Tap manual input to trigger navigation to /add/info
    await tester.tap(find.text('Digitar manualmente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Add Info Screen'), findsOneWidget);

    // Pop /add/info to simulate user cancelling / going back
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Verify we are back on BarcodeScanScreen and ScannerView is still active and mounted
    expect(find.byType(BarcodeScanScreen), findsOneWidget);
    expect(find.byType(ScannerView), findsOneWidget);

    // Resetting draft (e.g. from StepDoneScreen "Adicionar outro") also triggers cleanly
    container.read(addProductControllerProvider.notifier).reset();
    await tester.pump();

    container.dispose();
  });

  testWidgets('BarcodeScanScreen displays rich searching overlay with barcode and phases', (tester) async {
    final completer = Completer<ProductLookupResult?>();
    final fakeService = _FakeProductLookupService(completer);
    final container = ProviderContainer(
      overrides: [
        productLookupServiceProvider.overrideWithValue(fakeService),
      ],
    );

    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (context, state) => const BarcodeScanScreen(),
        ),
        GoRoute(
          path: '/add/info',
          builder: (context, state) => const Scaffold(body: Text('Add Info Screen')),
        ),
      ],
    );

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

    final scannerViewFinder = find.byType(ScannerView);
    expect(scannerViewFinder, findsOneWidget);
    final scannerViewWidget = tester.widget<ScannerView>(scannerViewFinder);

    // Trigger onBarcodeScanned callback
    scannerViewWidget.onBarcodeScanned?.call('7891000100103', null);
    await tester.pump();

    // Verify rich overlay appeared
    expect(find.text('Código: 7891000100103'), findsOneWidget);
    expect(find.text('Processando produto...'), findsOneWidget);
    expect(find.text('Consultando histórico da sua despensa...'), findsOneWidget);

    // Advance 700ms to trigger online search phase
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Buscando dados no catálogo online...'), findsOneWidget);

    // Complete lookup
    completer.complete(const ProductLookupResult(
      barcode: '7891000100103',
      name: 'Leite Integral Piracanjuba 1L',
      source: 'seed',
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Add Info Screen'), findsOneWidget);
    container.dispose();
  });

  testWidgets('Canceling product registration resets searching state and scanner does not stay stuck on Processando produto', (tester) async {
    final completer = Completer<ProductLookupResult?>();
    final fakeService = _FakeProductLookupService(completer);
    final container = ProviderContainer(
      overrides: [
        productLookupServiceProvider.overrideWithValue(fakeService),
      ],
    );

    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (context, state) => const BarcodeScanScreen(),
        ),
        GoRoute(
          path: '/add/info',
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    container.read(addProductControllerProvider.notifier).reset();
                    context.go('/scan');
                  },
                ),
              ],
            ),
            body: const Text('Add Info Screen'),
          ),
        ),
      ],
    );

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

    final scannerViewFinder = find.byType(ScannerView);
    expect(scannerViewFinder, findsOneWidget);
    final scannerViewWidget = tester.widget<ScannerView>(scannerViewFinder);

    // Trigger onBarcodeScanned callback
    scannerViewWidget.onBarcodeScanned?.call('7891000100103', null);
    await tester.pump();

    // Verify rich overlay appeared
    expect(find.text('Processando produto...'), findsOneWidget);

    // Complete lookup
    completer.complete(const ProductLookupResult(
      barcode: '7891000100103',
      name: 'Leite Integral Piracanjuba 1L',
      source: 'seed',
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Add Info Screen'), findsOneWidget);

    // User cancels registration via Close button (X)
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Verify we are back on BarcodeScanScreen
    expect(find.byType(BarcodeScanScreen), findsOneWidget);

    // CRITICAL: Ensure searching overlay is NOT shown and not stuck on Processando produto
    expect(find.text('Processando produto...'), findsNothing);
    expect(find.text('Buscando dados no catálogo online...'), findsNothing);

    // Verify ScannerView is active and re-armed
    final resumedScanner = tester.widget<ScannerView>(find.byType(ScannerView));
    expect(resumedScanner.isActive, isTrue);

    container.dispose();
  });

  testWidgets('ScannerView is inactive when Pantry branch is active in StatefulShellRoute', (tester) async {
    final container = ProviderContainer();

    final router = GoRouter(
      initialLocation: '/pantry',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return ActiveTabScope(
              activeIndex: navigationShell.currentIndex,
              child: Scaffold(
                body: navigationShell,
                bottomNavigationBar: NavigationBar(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: (index) => navigationShell.goBranch(index),
                  destinations: const [
                    NavigationDestination(icon: Icon(Icons.home), label: 'Despensa'),
                    NavigationDestination(icon: Icon(Icons.add), label: 'Adicionar'),
                  ],
                ),
              ),
            );
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/pantry',
                  builder: (context, state) => const Scaffold(body: Text('Pantry Content')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/add',
                  builder: (context, state) => const BarcodeScanScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );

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

    expect(find.text('Pantry Content'), findsOneWidget);

    // Any ScannerView in tree while on Pantry must be inactive
    final initialScanners = tester.widgetList<ScannerView>(find.byType(ScannerView));
    for (final sc in initialScanners) {
      expect(sc.isActive, isFalse);
    }

    // Switch to Add tab
    await tester.tap(find.text('Adicionar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(BarcodeScanScreen), findsOneWidget);
    final activeScanner = tester.widget<ScannerView>(find.byType(ScannerView));
    expect(activeScanner.isActive, isTrue);

    // Switch back to Pantry tab
    await tester.tap(find.text('Despensa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pantry Content'), findsOneWidget);

    // If BarcodeScanScreen is in the widget tree, its scanner MUST be inactive
    final scanners = tester.widgetList<ScannerView>(find.byType(ScannerView));
    for (final sc in scanners) {
      expect(sc.isActive, isFalse);
    }

    // Switch back to Add tab again
    await tester.tap(find.text('Adicionar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final resumedScanner = tester.widget<ScannerView>(find.byType(ScannerView));
    expect(resumedScanner.isActive, isTrue);

    container.dispose();
  });

  testWidgets('the camera stops while the add form covers the Adicionar tab', (tester) async {
    // Regression: the scanner lives in the tab's own navigator while the form
    // is pushed on the root one. It used to keep scanning behind the form and
    // open a second form when it saw the same package again.
    final container = ProviderContainer();
    final rootKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/add',
      observers: [rootRouteObserver],
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => ActiveTabScope(
            activeIndex: shell.currentIndex,
            child: Scaffold(body: shell),
          ),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/pantry', builder: (context, state) => const Text('Pantry Content')),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/add', builder: (context, state) => const BarcodeScanScreen()),
            ]),
          ],
        ),
        GoRoute(
          path: '/add/info',
          parentNavigatorKey: rootKey,
          builder: (context, state) => const Scaffold(body: Text('Add Info Screen')),
        ),
      ],
    );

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
    await tester.pump();

    ScannerView scanner() => tester.widget<ScannerView>(find.byType(ScannerView, skipOffstage: false));
    expect(scanner().isActive, isTrue);

    unawaited(router.push('/add/info'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Add Info Screen'), findsOneWidget);
    expect(scanner().isActive, isFalse, reason: 'camera must stop behind the form');

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(scanner().isActive, isTrue, reason: 'camera comes back when the form closes');

    container.dispose();
  });
}

class _FakeProductLookupService extends ProductLookupService {
  final Completer<ProductLookupResult?> completer;
  _FakeProductLookupService(this.completer) : super(sources: []);

  @override
  Future<ProductLookupResult?> lookup(String barcode) => completer.future;
}
