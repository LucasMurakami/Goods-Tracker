import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

class DispensaLivreApp extends StatelessWidget {
  const DispensaLivreApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp (not a bare WidgetsApp) so the app has a ScaffoldMessenger:
    // without it every "Desfazer" bar threw and undo never appeared.
    return MaterialApp.router(
      title: 'Dispensa Livre',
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
