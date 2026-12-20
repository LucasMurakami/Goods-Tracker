import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/widgets/floating_dock_nav_bar.dart';
import 'package:dispensa_livre/features/alerts/presentation/alerts_screen.dart';
import 'package:dispensa_livre/features/family/presentation/family_join_screen.dart';
import 'package:dispensa_livre/features/family/presentation/family_settings_screen.dart';
import 'package:dispensa_livre/features/family/presentation/family_setup_screen.dart';
import 'package:dispensa_livre/features/family/presentation/family_transfer_screen.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_item_detail_screen.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_product_info_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_expiry_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_details_screen.dart';
import 'package:dispensa_livre/features/add_product/presentation/step_done_screen.dart';
import 'package:dispensa_livre/features/receipt_import/presentation/receipt_review_screen.dart';
import 'package:dispensa_livre/features/receipt_import/presentation/receipt_scan_screen.dart';
import 'package:dispensa_livre/features/scanner/presentation/barcode_scan_screen.dart';
import 'package:dispensa_livre/features/settings/presentation/settings_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final RouteObserver<ModalRoute<void>> rootRouteObserver = RouteObserver<ModalRoute<void>>();

/// InheritedWidget that broadcasts the active branch index to all descendant branch screens.
class ActiveTabScope extends InheritedWidget {
  final int activeIndex;
  const ActiveTabScope({super.key, required this.activeIndex, required super.child});

  static int of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ActiveTabScope>()?.activeIndex ?? -1;
  }

  static int? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ActiveTabScope>()?.activeIndex;
  }

  @override
  bool updateShouldNotify(ActiveTabScope oldWidget) => activeIndex != oldWidget.activeIndex;
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  observers: [rootRouteObserver],
  initialLocation: '/pantry',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return ActiveTabScope(
          activeIndex: navigationShell.currentIndex,
          child: Consumer(
            builder: (context, ref, _) {
              final isPantrySelecting = ref.watch(pantrySelectionModeProvider);
              return Scaffold(
                body: navigationShell,
                extendBody: false,
                bottomNavigationBar: isPantrySelecting
                    ? null
                    : FloatingDockNavBar(
                        selectedIndex: navigationShell.currentIndex,
                        alertsCount: ref.watch(activeAlertsCountProvider),
                        onDestinationSelected: (index) {
                          navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
                        },
                      ),
              );
            },
          ),
        );
      },
      branches: [
        // Tab 1: Pantry
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/pantry',
              builder: (context, state) => const PantryScreen(),
              routes: [
                GoRoute(
                  path: 'item/:id',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final id = int.tryParse(state.pathParameters['id'] ?? '');
                    if (id != null) {
                      return PantryItemDetailScreen(itemId: id);
                    }
                    return const PantryScreen();
                  },
                ),
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final id = int.tryParse(state.pathParameters['id'] ?? '');
                    if (id != null) {
                      return PantryItemDetailScreen(itemId: id);
                    }
                    return const PantryScreen();
                  },
                ),
              ],
            ),
          ],
        ),
        // Tab 2: Add Product
        StatefulShellBranch(
          routes: [GoRoute(path: '/add', builder: (context, state) => const BarcodeScanScreen())],
        ),
        // Tab 3: Alerts
        StatefulShellBranch(
          routes: [GoRoute(path: '/alerts', builder: (context, state) => const AlertsScreen())],
        ),
      ],
    ),
    // Linear full-screen Add steps
    GoRoute(
      path: '/add/info',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const StepProductInfoScreen(),
    ),
    GoRoute(
      path: '/add/expiry',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const StepExpiryScreen(),
    ),
    GoRoute(
      path: '/add/details',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const StepDetailsScreen(),
    ),
    GoRoute(
      path: '/add/done',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const StepDoneScreen(),
    ),
    // Bulk add from a store receipt (NF-e PDF/XML or NFC-e QR code)
    GoRoute(
      path: '/add/receipt',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ReceiptImportHomeScreen(),
    ),
    GoRoute(
      path: '/add/receipt/scan',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ReceiptScanScreen(),
    ),
    GoRoute(
      path: '/add/receipt/review',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ReceiptReviewScreen(),
    ),
    // Settings
    GoRoute(
      path: '/settings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    // Family
    GoRoute(
      path: '/family/setup',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const FamilySetupScreen(),
    ),
    GoRoute(
      path: '/family/join',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const FamilyJoinScreen(),
    ),
    GoRoute(
      path: '/family/settings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final initialFamilyId = state.extra as String?;
        return FamilySettingsScreen(initialFamilyId: initialFamilyId);
      },
    ),
    GoRoute(
      path: '/family/transfer',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is Map<String, dynamic>) {
          return FamilyTransferScreen(
            familyId: extra['familyId'] as String?,
            initialSelectedIds: extra['initialSelectedIds'] as List<int>?,
          );
        }
        final ids = extra as List<int>?;
        return FamilyTransferScreen(initialSelectedIds: ids);
      },
    ),
    // Item Detail Root Fallback
    GoRoute(
      path: '/item/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id != null) {
          return PantryItemDetailScreen(itemId: id);
        }
        return const PantryScreen();
      },
    ),
  ],
);
