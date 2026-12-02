import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// Marketplace-style bottom navigation (inspired by iFood): a flat white bar
/// with a hairline top edge, labeled icons, the active tab in brand red, and a
/// prominent red "Adicionar" button in the middle (camera-first).
///
/// Keeps the constitution rules: exactly 3 labeled tabs, targets ≥ 56dp.
class FloatingDockNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final int alertsCount;

  const FloatingDockNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.alertsCount = 0,
  });

  void _select(int index) {
    FeedbackService.selection();
    onDestinationSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceDock,
        border: Border(top: BorderSide(color: AppTheme.borderHairline)),
        boxShadow: [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: l10n.navPantryShort,
                  isSelected: selectedIndex == 0,
                  onTap: () => _select(0),
                ),
              ),
              Expanded(child: _AddButton(isSelected: selectedIndex == 1, onTap: () => _select(1))),
              Expanded(
                child: _NavItem(
                  icon: Icons.notifications_none_rounded,
                  selectedIcon: Icons.notifications_rounded,
                  label: l10n.navAlerts,
                  isSelected: selectedIndex == 2,
                  badgeCount: alertsCount,
                  onTap: () => _select(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppTheme.brandRed : AppTheme.textSecondary;
    Widget iconWidget = Icon(isSelected ? selectedIcon : icon, size: 28, color: color);

    if (badgeCount > 0) {
      iconWidget = Badge(
        label: Text(
          badgeCount > 99 ? '99+' : '$badgeCount',
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppTheme.brandRed,
        offset: const Offset(10, -6),
        child: iconWidget,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget,
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _AddButton({required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).navAdd;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.brandRed,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x40D9261C), blurRadius: 8, offset: Offset(0, 3)),
                ],
              ),
              child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandRed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
