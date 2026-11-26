import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  IconData _getLocationIcon(String loc) {
    switch (loc) {
      case 'fridge':
        return Icons.kitchen;
      case 'freezer':
        return Icons.ac_unit;
      case 'lavabo':
        return Icons.clean_hands_outlined;
      default:
        return Icons.shelves;
    }
  }

  String _getLocationName(String loc, AppLocalizations l10n) {
    switch (loc) {
      case 'fridge':
        return l10n.locationFridge;
      case 'freezer':
        return l10n.locationFreezer;
      case 'lavabo':
        return l10n.locationLavabo;
      default:
        return l10n.locationPantry;
    }
  }

  Widget _buildCountdownBlock({
    required DateTime? expiry,
    required DateTime now,
    required AppLocalizations l10n,
  }) {
    if (expiry == null) {
      return Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppTheme.surfaceBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.all_inclusive, size: 18, color: AppTheme.textMuted),
            SizedBox(height: 2),
            Text(
              'S/ DATA',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMuted,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
    }

    final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
    final bool isExpired = days < 0;
    final bool isUrgent = days >= 0 && days <= 2;
    final bool isAttention = days >= 3 && days <= 7;

    final Color accentColor = isExpired
        ? AppTheme.swissRed
        : (isUrgent
            ? AppTheme.swissRed
            : (isAttention ? AppTheme.statusAttention : AppTheme.carbonBlack));

    final Color bgColor = isExpired
        ? AppTheme.statusExpiredBg
        : (isUrgent
            ? const Color(0xFFFFF1F2)
            : (isAttention ? AppTheme.statusAttentionBg : AppTheme.surfaceBackground));

    final String numeralText = isExpired
        ? (days.abs() > 99 ? '99+' : '${days.abs()}')
        : (days > 99 ? '99+' : '$days'.padLeft(2, '0'));

    final String unitText = isExpired
        ? 'D ATRÁS'
        : (days == 0
            ? 'HOJE'
            : (days == 1 ? 'AMANHÃ' : 'DIAS'));

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isExpired || isUrgent ? accentColor : AppTheme.borderHairline,
          width: isExpired || isUrgent ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            numeralText,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              height: 1.0,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unitText,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: accentColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final clock = ref.watch(clockProvider);
    final now = clock.now();
    final itemsAsync = ref.watch(activePantryItemsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceBackground,
      appBar: AppBar(
        title: Text(
          l10n.navAlerts,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppTheme.carbonBlack,
          ),
        ),
        elevation: 0,
        backgroundColor: AppTheme.surfaceCard,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
        ),
      ),
      body: itemsAsync.when(
        data: (items) {
          final expiredList = <PantryItemWithProduct>[];
          final urgentList = <PantryItemWithProduct>[];
          final attentionList = <PantryItemWithProduct>[];

          for (final it in items) {
            final urgency = ExpiryStatus.calculateUrgency(
              today: now,
              expirationDate: it.item.expirationDate,
              categoryKey: it.product.categoryKey,
            );
            if (urgency == ExpiryUrgency.expired) {
              expiredList.add(it);
            } else if (urgency == ExpiryUrgency.urgent) {
              urgentList.add(it);
            } else if (urgency == ExpiryUrgency.attention) {
              attentionList.add(it);
            }
          }

          if (expiredList.isEmpty && urgentList.isEmpty && attentionList.isEmpty) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceCard,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppTheme.statusOkBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.statusOk, width: 1.5),
                          ),
                          child: const Icon(Icons.check, size: 30, color: AppTheme.statusOk),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Tudo sob controle',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.carbonBlack,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Nenhum produto vencido ou com validade crítica nos próximos dias.',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final totalAlerts = expiredList.length + urgentList.length + attentionList.length;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  // --- TOP SUMMARY BANNER ---
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceCard,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        _summaryMetric(
                          label: 'VENCIDOS',
                          count: expiredList.length,
                          color: AppTheme.swissRed,
                        ),
                        Container(width: 1, height: 28, color: AppTheme.borderHairline),
                        _summaryMetric(
                          label: 'URGENTES',
                          count: urgentList.length,
                          color: AppTheme.statusUrgent,
                        ),
                        Container(width: 1, height: 28, color: AppTheme.borderHairline),
                        _summaryMetric(
                          label: 'ATENÇÃO',
                          count: attentionList.length,
                          color: AppTheme.statusAttention,
                        ),
                        Container(width: 1, height: 28, color: AppTheme.borderHairline),
                        _summaryMetric(
                          label: 'TOTAL',
                          count: totalAlerts,
                          color: AppTheme.carbonBlack,
                        ),
                      ],
                    ),
                  ),

                  // --- SECTIONS ---
                  if (expiredList.isNotEmpty) ...[
                    _sectionHeader('PRODUTOS VENCIDOS', expiredList.length, AppTheme.swissRed),
                    ...expiredList.map((i) => _itemTile(context, i, ExpiryUrgency.expired, l10n, now)),
                    const SizedBox(height: 16),
                  ],
                  if (urgentList.isNotEmpty) ...[
                    _sectionHeader('VENCEM HOJE OU AMANHÃ', urgentList.length, AppTheme.statusUrgent),
                    ...urgentList.map((i) => _itemTile(context, i, ExpiryUrgency.urgent, l10n, now)),
                    const SizedBox(height: 16),
                  ],
                  if (attentionList.isNotEmpty) ...[
                    _sectionHeader('ATENÇÃO (VENCEM LOGO)', attentionList.length, AppTheme.statusAttention),
                    ...attentionList.map((i) => _itemTile(context, i, ExpiryUrgency.attention, l10n, now)),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.carbonBlack)),
        error: (err, _) => Center(child: Text('Erro: $err')),
      ),
    );
  }

  Widget _summaryMetric({
    required String label,
    required int count,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: count > 0 ? color : AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMuted,
              letterSpacing: 0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.8,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
          ),
        ],
      ),
    );
  }

  Widget _itemTile(
    BuildContext context,
    PantryItemWithProduct item,
    ExpiryUrgency urgency,
    AppLocalizations l10n,
    DateTime now,
  ) {
    final expiry = item.item.expirationDate;
    final String unitStr = item.item.quantity > 1 ? l10n.unitPlural : l10n.unitSingle;
    final String qtyText = '${item.item.quantity} $unitStr';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderHairline, width: 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/pantry/item/${item.item.id}'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ProductThumb(
                  imageUrl: item.product.imageUrl,
                  photoPath: item.product.photoPath,
                  categoryKey: item.product.categoryKey,
                  size: 48,
                  borderRadius: 6,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.carbonBlack,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            _getLocationIcon(item.item.location),
                            size: 13,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: _getLocationName(item.item.location, l10n),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary,
                                ),
                                children: [
                                  const TextSpan(
                                    text: ' • ',
                                    style: TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  TextSpan(
                                    text: qtyText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.carbonBlack,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _buildCountdownBlock(expiry: expiry, now: now, l10n: l10n),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
