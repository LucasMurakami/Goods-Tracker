import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';

/// Segmented radial arc gauge displaying pantry consumption & expiration status,
/// directly inspired by the health/calorie arc dashboard meter in the rebrand spec.
class PantryHealthArcGauge extends StatelessWidget {
  final int totalItems;
  final int safeCount;
  final int attentionCount;
  final int urgentCount;
  final int expiredCount;

  const PantryHealthArcGauge({
    super.key,
    required this.totalItems,
    this.safeCount = 0,
    this.attentionCount = 0,
    this.urgentCount = 0,
    this.expiredCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateFormatted = DateFormat("d 'de' MMM", 'pt_BR').format(now);

    String statusSubtitle;
    Color statusSubtitleColor;

    if (expiredCount > 0) {
      statusSubtitle = '$expiredCount produto${expiredCount > 1 ? 's' : ''} vencido${expiredCount > 1 ? 's' : ''}';
      statusSubtitleColor = AppTheme.statusExpired;
    } else if (urgentCount > 0) {
      statusSubtitle = '$urgentCount a consumir esta semana';
      statusSubtitleColor = AppTheme.accentCoral;
    } else if (attentionCount > 0) {
      statusSubtitle = '$attentionCount para consumir em breve';
      statusSubtitleColor = AppTheme.accentAmber;
    } else if (totalItems > 0) {
      statusSubtitle = 'Tudo em dia na dispensa ✓';
      statusSubtitleColor = AppTheme.statusOk;
    } else {
      statusSubtitle = 'Nenhum produto cadastrado';
      statusSubtitleColor = AppTheme.textMuted;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderHairline, width: 1.0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x081C1B1A),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            height: 140,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ArcSegmentsPainter(
                      totalItems: totalItems,
                      safeCount: safeCount,
                      urgentCount: urgentCount + attentionCount,
                      expiredCount: expiredCount,
                    ),
                  ),
                ),
                // Center Readout
                Positioned(
                  bottom: 4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: AppTheme.accentCoralSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: AppTheme.accentCoral,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateFormatted,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$totalItems ${totalItems == 1 ? 'item' : 'itens'}',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          statusSubtitle,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusSubtitleColor,
                          ),
                        ),
                      ),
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

class _ArcSegmentsPainter extends CustomPainter {
  final int totalItems;
  final int safeCount;
  final int urgentCount;
  final int expiredCount;

  static const int totalSegments = 14;

  _ArcSegmentsPainter({
    required this.totalItems,
    required this.safeCount,
    required this.urgentCount,
    required this.expiredCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.98);
    final radius = size.width * 0.44;

    const startAngle = math.pi; // Left edge
    const sweepTotal = math.pi; // Semicircle

    const segmentAngle = sweepTotal / totalSegments;
    const gapAngle = 0.055; // Radians of spacing between chunky segments
    const activeSweep = segmentAngle - gapAngle;

    // Determine how many segments are filled by urgent vs safe
    int urgentSegments = 0;
    int safeSegments = 0;
    int expiredSegments = 0;

    if (totalItems > 0) {
      if (expiredCount > 0) {
        expiredSegments = math.max(1, ((expiredCount / totalItems) * totalSegments).round());
      }
      if (urgentCount > 0) {
        urgentSegments = math.max(1, ((urgentCount / totalItems) * totalSegments).round());
      }
      safeSegments = totalSegments - (urgentSegments + expiredSegments);
      if (safeSegments < 0) safeSegments = 0;
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < totalSegments; i++) {
      final angle = startAngle + (i * segmentAngle);

      Color segmentColor;
      if (totalItems == 0) {
        segmentColor = const Color(0xFFEBE4D8);
      } else if (i < expiredSegments) {
        segmentColor = AppTheme.statusExpired;
      } else if (i < (expiredSegments + urgentSegments)) {
        segmentColor = AppTheme.accentCoral;
      } else {
        segmentColor = const Color(0xFFF0E8DC);
      }

      paint.color = segmentColor;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        angle + (gapAngle / 2),
        activeSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArcSegmentsPainter oldDelegate) {
    return oldDelegate.totalItems != totalItems ||
        oldDelegate.safeCount != safeCount ||
        oldDelegate.urgentCount != urgentCount ||
        oldDelegate.expiredCount != expiredCount;
  }
}
