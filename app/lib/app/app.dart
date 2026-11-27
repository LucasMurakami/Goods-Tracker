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
      locale: const Locale('pt', 'BR'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'BR'),
        Locale('pt', ''),
      ],
    );
  }
}
