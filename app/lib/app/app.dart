import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/family/data/family_sync_service.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

class DispensaLivreApp extends ConsumerStatefulWidget {
  const DispensaLivreApp({super.key});

  @override
  ConsumerState<DispensaLivreApp> createState() => _DispensaLivreAppState();
}

class _DispensaLivreAppState extends ConsumerState<DispensaLivreApp>
    with WidgetsBindingObserver {
  Timer? _periodicSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(defaultPantryProvider);
      ref.read(alertPantriesProvider);
      ref.read(familySyncServiceProvider).syncNow();
      _startPeriodicSync();
    });
  }

  void _startPeriodicSync() {
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final activePantry = ref.read(activePantryProvider);
      if (activePantry != 'personal') {
        ref.read(familySyncServiceProvider).syncNow(onlyFamilyId: activePantry);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(familySyncServiceProvider).syncNow();
      _startPeriodicSync();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _periodicSyncTimer?.cancel();
      _periodicSyncTimer = null;
    }
  }

  @override
  void dispose() {
    _periodicSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(activePantryProvider, (prev, next) {
      if (next != 'personal' && next != prev) {
        ref.read(familySyncServiceProvider).syncNow();
      }
    });
    ref.listen(familyPantriesStreamProvider, (_, next) {
      next.whenData((families) {
        final defaultPantry = ref.read(defaultPantryProvider);
        if (defaultPantry != 'personal' && !families.any((f) => f.id == defaultPantry)) {
          ref.read(defaultPantryProvider.notifier).setDefaultPantry('personal', switchActive: false);
        }
        final activePantry = ref.read(activePantryProvider);
        if (activePantry != 'personal' && !families.any((f) => f.id == activePantry)) {
          ref.read(activePantryProvider.notifier).setPantry('personal');
        }
        final customAlerts = ref.read(alertPantriesProvider);
        if (customAlerts != null) {
          for (final id in customAlerts) {
            if (id != 'personal' && !families.any((f) => f.id == id)) {
              ref.read(alertPantriesProvider.notifier).removePantry(id);
            }
          }
        }
      });
    });

    // MaterialApp (not a bare WidgetsApp) so the app has a ScaffoldMessenger:
    // without it every "Desfazer" bar threw and undo never appeared.
    return MaterialApp.router(
      title: 'Despensa Livre',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
      // The base sizes are already large (17–19sp body). Past 1.3× the
      // phone's font setting stops helping: lines break mid-word and labels
      // collide, which is what made text hard to read on small screens.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppTheme.maxTextScale,
        child: child ?? const SizedBox.shrink(),
      ),
      locale: const Locale('pt', 'BR'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('pt', 'BR'), Locale('pt', '')],
    );
  }
}
