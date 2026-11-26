import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';

/// Floating dark pill navigation dock directly inspired by the rebrand reference design.
/// Features a prominent elevated warm coral camera/scanner center button.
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 70,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDock,
          borderRadius: BorderRadius.circular(35),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 22,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // 1. Pantry / Home
            Expanded(
              child: _buildDockItem(
                index: 0,
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2,
                label: 'Dispensa',
                isSelected: selectedIndex == 0,
              ),
            ),

            // 2. Center Scanner (Elevated Coral Rounded Square)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                FeedbackService.selection();
                onDestinationSelected(1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.accentCoral,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55FF7547),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Adicionar',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentCoral,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. Alerts
            Expanded(
              child: _buildDockItem(
                index: 2,
                icon: Icons.notifications_none_rounded,
                selectedIcon: Icons.notifications_rounded,
                label: 'Avisos',
                isSelected: selectedIndex == 2,
                badgeCount: alertsCount,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required bool isSelected,
    int badgeCount = 0,
  }) {
    Widget iconWidget = Icon(
      isSelected ? selectedIcon : icon,
      size: 24,
      color: isSelected ? Colors.white : const Color(0xFF9E9B95),
    );

    if (badgeCount > 0) {
      iconWidget = Badge(
        label: Text(
          badgeCount > 99 ? '99+' : '$badgeCount',
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppTheme.swissRed,
        offset: const Offset(8, -4),
        child: iconWidget,
      );
    }

    return InkWell(
      onTap: () {
        FeedbackService.selection();
        onDestinationSelected(index);
      },
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget,
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF9E9B95),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
