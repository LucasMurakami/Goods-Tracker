import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// Reusable universal back button component that navigates backwards
/// through the navigation stack, or safely falls back to a given route.
class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String? fallbackRoute;
  final Color? color;
  final double size;
  /// Defaults to the localized "Voltar".
  final String? tooltip;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.fallbackRoute,
    this.color,
    this.size = 28,
    this.tooltip,
  });

  /// Universal backwards navigation helper.
  /// Follows the path backwards like a browser back button,
  /// with a safe fallback route if the navigator stack cannot pop.
  static void goBack(BuildContext context, {String? fallbackRoute}) {
    if (context.canPop()) {
      context.pop();
    } else if (fallbackRoute != null) {
      context.go(fallbackRoute);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back, size: size, color: color),
      tooltip: tooltip ?? AppLocalizations.of(context).btnBack,
      onPressed: () {
        if (onPressed != null) {
          onPressed!();
        } else {
          goBack(context, fallbackRoute: fallbackRoute);
        }
      },
    );
  }
}
