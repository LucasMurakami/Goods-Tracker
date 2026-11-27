import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';

/// One place for the plain-language expiry wording used across the app
/// ("Vence hoje", "Venceu há 3 dias", "Vence em cerca de 2 meses"…).
class ExpiryText {
  ExpiryText._();

  /// Short status, as shown in badges: "Vence em 5 dias", "Venceu ontem".
  static String status(AppLocalizations l10n, DateTime now, DateTime? expiry) {
    if (expiry == null) return l10n.statusNoDate;
    final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
    if (days < 0) return l10n.statusExpiredDaysAgo(-days);
    if (days == 0) return l10n.statusExpiresToday;
    if (days == 1) return l10n.statusExpiresTomorrow;
    return l10n.statusExpiresInDays(days);
  }

  /// Friendlier rounding for far-away dates picked in the add flow:
  /// "Vence em cerca de 3 meses" instead of "Vence em 92 dias".
  static String relative(AppLocalizations l10n, DateTime now, DateTime date) {
    final days = ExpiryStatus.daysRemaining(today: now, expirationDate: date);
    if (days < 0) return l10n.relativeExpired(-days);
    if (days == 0) return l10n.relativeToday;
    if (days == 1) return l10n.relativeTomorrow;
    if (days < 30) return l10n.relativeDays(days);
    if (days < 365) return l10n.relativeMonths((days / 30).round());
    return l10n.relativeYears((days / 365).round());
  }
}

/// Colors for each urgency, shared by badges and countdown tiles.
class ExpiryColors {
  final Color foreground;
  final Color background;
  final IconData icon;

  const ExpiryColors(this.foreground, this.background, this.icon);

  static ExpiryColors of(ExpiryUrgency urgency) {
    switch (urgency) {
      case ExpiryUrgency.ok:
        return const ExpiryColors(AppTheme.statusOk, AppTheme.statusOkBg, Icons.check_circle_rounded);
      case ExpiryUrgency.attention:
        return const ExpiryColors(AppTheme.statusAttention, AppTheme.statusAttentionBg, Icons.schedule_rounded);
      case ExpiryUrgency.urgent:
        return const ExpiryColors(AppTheme.statusUrgent, AppTheme.statusUrgentBg, Icons.warning_amber_rounded);
      case ExpiryUrgency.expired:
        return const ExpiryColors(AppTheme.statusExpired, AppTheme.statusExpiredBg, Icons.error_rounded);
      case ExpiryUrgency.noDate:
        return const ExpiryColors(AppTheme.textSecondary, AppTheme.surfaceCardTinted, Icons.event_busy_rounded);
    }
  }
}

/// A square "days left" tile: big number on top, a short word below
/// ("5 / dias", "HOJE", "VENCEU"). Text is never smaller than 12sp and the
/// whole tile is announced as the full status sentence for TalkBack.
class ExpiryCountdown extends StatelessWidget {
  final DateTime? expiry;
  final DateTime now;
  final String? categoryKey;
  final double size;

  const ExpiryCountdown({
    super.key,
    required this.expiry,
    required this.now,
    this.categoryKey,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: categoryKey,
    );
    final colors = ExpiryColors.of(urgency);

    Widget top;
    String? bottom;
    if (expiry == null) {
      top = Icon(Icons.event_busy_rounded, size: size * 0.38, color: colors.foreground);
      bottom = l10n.countdownNoDate;
    } else {
      final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry!);
      if (days < 0) {
        top = Icon(Icons.error_rounded, size: size * 0.38, color: colors.foreground);
        bottom = l10n.countdownExpired;
      } else if (days == 0) {
        top = _word(l10n.countdownToday, colors.foreground);
      } else if (days == 1) {
        top = _word(l10n.countdownTomorrow, colors.foreground);
      } else {
        top = Text(
          days > 999 ? '999+' : '$days',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w900,
            height: 1.0,
            color: colors.foreground,
          ),
        );
        bottom = l10n.countdownDays(days);
      }
    }

    return Semantics(
      label: ExpiryText.status(l10n, now, expiry),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.all(4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              top,
              if (bottom != null) ...[
                const SizedBox(height: 2),
                Text(
                  bottom,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: colors.foreground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _word(String text, Color color) => Text(
        text,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      );
}
