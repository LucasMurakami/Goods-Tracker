import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

class DispensaLivreApp extends StatelessWidget {
  const DispensaLivreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ShadApp.router(
      title: 'Dispensa Livre',
      theme: ShadThemeData(
        colorScheme: const ShadZincColorScheme.light(),
        brightness: Brightness.light,
      ),
      builder: (context, child) => Theme(
        data: AppTheme.lightTheme,
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: appRouter,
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
