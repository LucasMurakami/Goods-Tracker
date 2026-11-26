import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/scanner/lookup/product_lookup_source.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

/// Explicit phases for barcode product lookup
enum BarcodeLookupPhase {
  idle,
  searchingLocal,
  searchingOnline,
}

class BarcodeScanScreen extends ConsumerStatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  ConsumerState<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends ConsumerState<BarcodeScanScreen> with RouteAware {
  final GlobalKey<ScannerViewState> _scannerKey = GlobalKey<ScannerViewState>();

  BarcodeLookupPhase _lookupPhase = BarcodeLookupPhase.idle;
  String? _scannedBarcode;
  Timer? _searchPhaseTimer;
  bool _isRouteTop = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      rootRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    rootRouteObserver.unsubscribe(this);
    _searchPhaseTimer?.cancel();
    super.dispose();
  }

  @override
  void didPushNext() {
    if (mounted) {
      setState(() => _isRouteTop = false);
    }
  }

  @override
  void didPopNext() {
    if (mounted) {
      setState(() => _isRouteTop = true);
      _resetLookup();
      _scannerKey.currentState?.resetScanner();
    }
  }

  void _startLookup(String barcode) {
    setState(() {
      _lookupPhase = BarcodeLookupPhase.searchingLocal;
      _scannedBarcode = barcode;
    });

    _searchPhaseTimer?.cancel();
    _searchPhaseTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted && _lookupPhase == BarcodeLookupPhase.searchingLocal) {
        setState(() => _lookupPhase = BarcodeLookupPhase.searchingOnline);
      }
    });
  }

  void _resetLookup() {
    _searchPhaseTimer?.cancel();
    _searchPhaseTimer = null;
    if (mounted && _lookupPhase != BarcodeLookupPhase.idle) {
      setState(() {
        _lookupPhase = BarcodeLookupPhase.idle;
        _scannedBarcode = null;
      });
    } else {
      _lookupPhase = BarcodeLookupPhase.idle;
      _scannedBarcode = null;
    }
  }

  Future<void> _handleBarcodeScanned(String barcode, DateTime? gs1Expiry) async {
    if (_lookupPhase != BarcodeLookupPhase.idle) return;

    _startLookup(barcode);

    ProductLookupResult? result;
    try {
      final lookupService = ref.read(productLookupServiceProvider);
      result = await lookupService.lookup(barcode);
    } catch (e) {
      debugPrint('Error looking up barcode $barcode: $e');
    } finally {
      _resetLookup();
    }

    if (!mounted) return;

    final controller = ref.read(addProductControllerProvider.notifier);
    controller.reset();
    controller.setBarcode(barcode);

    if (result != null) {
      controller.setName(result.name);
      if (result.brand != null) controller.setBrand(result.brand);
      if (result.quantityLabel != null) controller.setQuantityLabel(result.quantityLabel);
      if (result.imageUrl != null) controller.setImageUrl(result.imageUrl);
      if (result.photoPath != null) controller.setPhotoPath(result.photoPath);
      if (result.categoryKey != null) controller.setCategory(result.categoryKey!);
      if (result.lastPriceCents != null && result.lastPriceDate != null) {
        controller.setLastPrice(result.lastPriceCents, result.lastPriceDate);
      }
    }

    if (gs1Expiry != null) {
      controller.setExpirationDate(gs1Expiry);
    }

    await context.push('/add/info');
    if (mounted) {
      ref.read(addProductControllerProvider.notifier).reset();
      _scannerKey.currentState?.resetScanner();
    }
  }

  void _handleManualFallback() async {
    if (_lookupPhase != BarcodeLookupPhase.idle) return;
    _resetLookup();
    ref.read(addProductControllerProvider.notifier).reset();
    await context.push('/add/info');
    if (mounted) {
      ref.read(addProductControllerProvider.notifier).reset();
      _scannerKey.currentState?.resetScanner();
    }
  }

  Widget _buildSearchingOverlay(BuildContext context, AppLocalizations l10n) {
    final isOnline = _lookupPhase == BarcodeLookupPhase.searchingOnline;

    return Container(
      color: Colors.black.withValues(alpha: 0.75),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.6),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                  blurRadius: 32,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_scannedBarcode != null) ...[
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width - 96,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 20,
                          color: Color(0xFF4ADE80),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${l10n.scannerBarcodeLabel} $_scannedBarcode',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              decoration: TextDecoration.none,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                const SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF22C55E)),
                    strokeWidth: 4,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.scannerSearchingTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    isOnline
                        ? l10n.scannerSearchingOnline
                        : l10n.scannerSearchingLocal,
                    key: ValueKey<bool>(isOnline),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isOnline
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF94A3B8),
                      fontSize: 15,
                      fontWeight: isOnline ? FontWeight.w600 : FontWeight.normal,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Re-arm scanner when draft is reset (e.g. from "Adicionar outro" in StepDoneScreen or Cancel in step screens)
    ref.listen(addProductControllerProvider, (previous, next) {
      if (next.name.isEmpty && next.barcode == null) {
        _resetLookup();
        _scannerKey.currentState?.resetScanner();
      }
    });

    final activeTab = ActiveTabScope.maybeOf(context);
    final shell = StatefulNavigationShell.maybeOf(context);
    final routerState = GoRouterState.of(context);
    final isRouteScanner = routerState.matchedLocation == '/add' || routerState.matchedLocation == '/scan';
    final isTabActive = activeTab != null
        ? activeTab == 1
        : (shell != null ? shell.currentIndex == 1 : isRouteScanner);
    final isScannerActive = isTabActive && _isRouteTop && _lookupPhase == BarcodeLookupPhase.idle;

    return Stack(
      children: [
        ScannerView(
          key: _scannerKey,
          mode: ScannerMode.barcode,
          isActive: isScannerActive,
          onBarcodeScanned: _handleBarcodeScanned,
          onManualFallback: _handleManualFallback,
        ),
        if (_lookupPhase != BarcodeLookupPhase.idle) _buildSearchingOverlay(context, l10n),
      ],
    );
  }
}
