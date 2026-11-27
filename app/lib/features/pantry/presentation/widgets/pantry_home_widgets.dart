import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';

/// Round icon tile with a label underneath — the marketplace "category row"
/// pattern (iFood's Restaurantes / Mercado / Farmácia shortcuts), used here for
/// storage locations. Fully labeled, ≥ 56dp target, selected state is shown by
/// color AND a thicker ring AND bold text (never color alone).
class LocationTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const LocationTile({
    super.key,
    required this.label,
    required this.icon,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label, $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.brandRedSoft : AppTheme.surfaceCardTinted,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppTheme.brandRed : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: 28,
                      color: isSelected ? AppTheme.brandRed : AppTheme.textPrimary,
                    ),
                  ),
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.brandRed : AppTheme.carbonBlack,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? AppTheme.brandRed : AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded filter pill (iFood's "Ordenar ▾ / Entrega grátis" chips).
class PillChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isActive;
  final bool showDropdown;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;

  const PillChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.isActive = false,
    this.showDropdown = false,
    this.onClear,
    this.clearTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? Colors.white : AppTheme.textPrimary;
    return Material(
      color: isActive ? AppTheme.carbonBlack : AppTheme.surfaceCardTinted,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.only(left: 14, right: onClear != null ? 4 : 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              if (showDropdown && onClear == null) ...[
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded, size: 22, color: fg),
              ],
              if (onClear != null)
                IconButton(
                  onPressed: onClear,
                  tooltip: clearTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 20, color: fg),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bold section title with an optional colored icon and supporting line —
/// the "Últimas lojas / Famosos no iFood" shelf header pattern.
class PantrySectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? accent;
  final int? count;

  const PantrySectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.accent,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppTheme.textPrimary;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count != null ? '$title ($count)' : title,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
