import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';

/// Primary-action button: ≥ 56dp tall (constitution I), large bold label,
/// readable in its disabled state too (dark grey text on light grey).
class BigButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isPrimary;
  final bool isDestructive;

  /// Quiet second choice: grey fill, dark text. Sits under a red primary
  /// without competing with it (two red buttons read as two equal choices).
  final bool tonal;

  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = true,
    this.isDestructive = false,
    this.tonal = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onPressed != null;
    final accent = isDestructive ? AppTheme.statusExpired : theme.colorScheme.primary;
    final Color fg = !enabled
        ? AppTheme.textSecondary
        : tonal
        ? AppTheme.textPrimary
        : (isPrimary ? Colors.white : accent);

    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: tonal ? 18 : 20,
      fontWeight: FontWeight.w700,
      color: fg,
    );

    // Icon and label on one line when they fit. When a long label or very
    // large system text needs two lines, the (decorative) icon steps aside so
    // the words get the whole width and the button stays compact.
    // Width is estimated from the screen (buttons are always full width,
    // inside ~20dp page margins) rather than a LayoutBuilder, which breaks
    // inside scroll views that measure intrinsic height.
    final labelText = Text(
      label,
      style: textStyle,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    Widget content = labelText;
    if (icon != null) {
      final available = MediaQuery.sizeOf(context).width.clamp(0.0, 640.0) - 96;
      final painter = TextPainter(
        text: TextSpan(text: label, style: textStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final fits = painter.width + 26 + 10 <= available;
      painter.dispose();
      if (fits) {
        content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26, color: fg),
            const SizedBox(width: 10),
            labelText,
          ],
        );
      }
    }

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    if (tonal) {
      return TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          backgroundColor: AppTheme.surfaceCardTinted,
          foregroundColor: AppTheme.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: shape,
        ),
        onPressed: onPressed,
        child: content,
      );
    }

    if (isPrimary) {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 58),
          backgroundColor: accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.surfaceCardTinted,
          shape: shape,
          elevation: 0,
        ),
        onPressed: onPressed,
        child: content,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 58),
        side: BorderSide(color: enabled ? accent : AppTheme.borderHairline, width: 1.5),
        shape: shape,
        elevation: 0,
      ),
      onPressed: onPressed,
      child: content,
    );
  }
}
