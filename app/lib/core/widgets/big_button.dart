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

  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = true,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onPressed != null;
    final accent = isDestructive ? AppTheme.statusExpired : theme.colorScheme.primary;
    final Color fg = !enabled
        ? AppTheme.textSecondary
        : (isPrimary ? Colors.white : accent);

    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: fg,
    );

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 26, color: fg),
          const SizedBox(width: 12),
        ],
        Flexible(
          child: Text(
            label,
            style: textStyle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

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
