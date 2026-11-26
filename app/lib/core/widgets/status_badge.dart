import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';

class StatusBadge extends StatelessWidget {
  final ExpiryUrgency urgency;
  final String label;

  const StatusBadge({
    super.key,
    required this.urgency,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (urgency) {
      case ExpiryUrgency.ok:
        bg = AppTheme.statusOkBg;
        fg = AppTheme.statusOk;
        break;
      case ExpiryUrgency.attention:
        bg = AppTheme.statusAttentionBg;
        fg = AppTheme.statusAttention;
        break;
      case ExpiryUrgency.urgent:
        bg = AppTheme.statusUrgentBg;
        fg = AppTheme.statusUrgent;
        break;
      case ExpiryUrgency.expired:
        bg = AppTheme.statusExpiredBg;
        fg = AppTheme.statusExpired;
        break;
      case ExpiryUrgency.noDate:
        bg = Colors.grey.shade200;
        fg = AppTheme.textSecondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: fg.withValues(alpha: 0.35), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: fg,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: 0.2,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
