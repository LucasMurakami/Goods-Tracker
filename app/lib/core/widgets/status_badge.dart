import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';

/// Expiry status as icon + text + color (never color alone).
class StatusBadge extends StatelessWidget {
  final ExpiryUrgency urgency;
  final String label;
  final bool large;

  const StatusBadge({
    super.key,
    required this.urgency,
    required this.label,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = ExpiryColors.of(urgency);
    return Container(
      padding: large
          ? const EdgeInsets.fromLTRB(10, 8, 14, 8)
          : const EdgeInsets.fromLTRB(7, 4, 10, 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(large ? 12 : 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(colors.icon, size: large ? 24 : 18, color: colors.foreground),
          SizedBox(width: large ? 8 : 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: large ? 19 : 15,
                fontWeight: FontWeight.w800,
                color: colors.foreground,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
