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
    IconData icon;

    switch (urgency) {
      case ExpiryUrgency.ok:
        bg = AppTheme.statusOkBg;
        fg = AppTheme.statusOk;
        icon = Icons.check_circle_rounded;
        break;
      case ExpiryUrgency.attention:
        bg = AppTheme.statusAttentionBg;
        fg = AppTheme.statusAttention;
        icon = Icons.schedule_rounded;
        break;
      case ExpiryUrgency.urgent:
        bg = AppTheme.statusUrgentBg;
        fg = AppTheme.statusUrgent;
        icon = Icons.warning_amber_rounded;
        break;
      case ExpiryUrgency.expired:
        bg = AppTheme.statusExpiredBg;
        fg = AppTheme.statusExpired;
        icon = Icons.error_rounded;
        break;
      case ExpiryUrgency.noDate:
        bg = AppTheme.surfaceCardTinted;
        fg = AppTheme.textSecondary;
        icon = Icons.event_busy_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: fg,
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
