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
                      border: Border.all(color: isSelected ? AppTheme.brandRed : Colors.transparent, width: 2.5),
                    ),
                    child: Icon(icon, size: 28, color: isSelected ? AppTheme.brandRed : AppTheme.textPrimary),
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
              // A little air on each side so neighbouring names never touch
              // ("DespensaGeladeira") when the phone uses large text.
              // Five names share one row: cap their growth so they stay the
              // same size instead of each shrinking by a different amount.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                        color: isSelected ? AppTheme.brandRed : AppTheme.textPrimary,
                      ),
                    ),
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
              if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 6)],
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

/// Full-bleed red promo card, like a delivery app's home banner: points at
/// the bulk import from a store receipt. The whole card is the button.
class ReceiptPromoBanner extends StatelessWidget {
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onTap;

  const ReceiptPromoBanner({
    super.key,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Semantics(
        button: true,
        label: '$title $body $actionLabel',
        excludeSemantics: true,
        child: Material(
          color: AppTheme.brandRed,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                // Soft darker disc behind the ticket, for depth.
                const Positioned(
                  right: -36,
                  top: -30,
                  child: SizedBox(
                    width: 170,
                    height: 170,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Color(0xFFC21F16), shape: BoxShape.circle),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              body,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.qr_code_scanner_rounded, size: 22, color: AppTheme.brandRed),
                                  const SizedBox(width: 8),
                                  Text(
                                    actionLabel,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.brandRed,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const _ReceiptTicket(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A little store receipt drawn in code: printed lines, a total, the QR code.
class _ReceiptTicket extends StatelessWidget {
  const _ReceiptTicket();

  @override
  Widget build(BuildContext context) {
    Widget line(double w, {Color color = const Color(0xFFD9D9D9)}) => Container(
      width: w,
      height: 5,
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
    );
    return Transform.rotate(
      angle: 0.08,
      child: Container(
        width: 74,
        padding: const EdgeInsets.fromLTRB(9, 10, 9, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 12, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(40, color: const Color(0xFF9E9E9E)),
            const SizedBox(height: 3),
            line(54),
            line(44),
            line(50),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                line(22, color: const Color(0xFF9E9E9E)),
                line(18, color: AppTheme.brandRed),
              ],
            ),
            const Center(child: Icon(Icons.qr_code_2_rounded, size: 34, color: AppTheme.carbonBlack)),
          ],
        ),
      ),
    );
  }
}
