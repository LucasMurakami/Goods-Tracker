import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

/// "Avisos" tab (spec US6, AC6.1): expired first, then today/tomorrow, then
/// soon. Always reads the whole pantry, never the filtered list from the
/// Minha Dispensa tab.
class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  static IconData locationIcon(String loc) {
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

  static String locationName(String loc, AppLocalizations l10n) {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final itemsAsync = ref.watch(allActivePantryItemsStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceSunken,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceCard,
        title: Semantics(
          header: true,
          child: Text(
            l10n.alertsTitle,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontWeight: FontWeight.w800,
              fontSize: 28,
              color: AppTheme.carbonBlack,
              letterSpacing: -0.5,
            ),
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
        ),
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.carbonBlack)),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              l10n.loadError,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, color: AppTheme.textSecondary),
            ),
          ),
        ),
        data: (items) {
          final expired = <PantryItemWithProduct>[];
          final urgent = <PantryItemWithProduct>[];
          final attention = <PantryItemWithProduct>[];

          for (final it in items) {
            switch (ExpiryStatus.calculateUrgency(
              today: now,
              expirationDate: it.item.expirationDate,
              categoryKey: it.product.categoryKey,
            )) {
              case ExpiryUrgency.expired:
                expired.add(it);
              case ExpiryUrgency.urgent:
                urgent.add(it);
              case ExpiryUrgency.attention:
                attention.add(it);
              case ExpiryUrgency.ok:
              case ExpiryUrgency.noDate:
                break;
            }
          }
          int byDate(PantryItemWithProduct a, PantryItemWithProduct b) =>
              a.item.expirationDate!.compareTo(b.item.expirationDate!);
          expired.sort(byDate);
          urgent.sort(byDate);
          attention.sort(byDate);

          if (expired.isEmpty && urgent.isEmpty && attention.isEmpty) {
            return _EmptyAlerts(l10n: l10n);
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  _Summary(
                    expired: expired.length,
                    urgent: urgent.length,
                    attention: attention.length,
                    l10n: l10n,
                  ),
                  if (expired.isNotEmpty) ...[
                    _SectionHeader(
                      title: l10n.alertsGroupExpired,
                      count: expired.length,
                      color: AppTheme.statusExpired,
                      icon: Icons.error_rounded,
                    ),
                    for (final i in expired) _AlertTile(entry: i, now: now),
                  ],
                  if (urgent.isNotEmpty) ...[
                    _SectionHeader(
                      title: l10n.alertsGroupUrgent,
                      count: urgent.length,
                      color: AppTheme.statusUrgent,
                      icon: Icons.warning_amber_rounded,
                    ),
                    for (final i in urgent) _AlertTile(entry: i, now: now),
                  ],
                  if (attention.isNotEmpty) ...[
                    _SectionHeader(
                      title: l10n.alertsGroupAttention,
                      count: attention.length,
                      color: AppTheme.statusAttention,
                      icon: Icons.schedule_rounded,
                    ),
                    for (final i in attention) _AlertTile(entry: i, now: now),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyAlerts extends StatelessWidget {
  final AppLocalizations l10n;
  const _EmptyAlerts({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: AppTheme.statusOkBg, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 52, color: AppTheme.statusOk),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.alertsEmptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.carbonBlack,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.alertsEmptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 18,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final int expired;
  final int urgent;
  final int attention;
  final AppLocalizations l10n;

  const _Summary({
    required this.expired,
    required this.urgent,
    required this.attention,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    Widget metric(String label, int count, Color color) => Expanded(
          child: Semantics(
            label: '$count $label',
            excludeSemantics: true,
            child: Column(
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: count > 0 ? color : AppTheme.textMuted,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: Row(
        children: [
          metric(l10n.alertsCountExpired, expired, AppTheme.statusExpired),
          Container(width: 1, height: 36, color: AppTheme.borderHairline),
          metric(l10n.alertsCountUrgent, urgent, AppTheme.statusUrgent),
          Container(width: 1, height: 36, color: AppTheme.borderHairline),
          metric(l10n.alertsCountAttention, attention, AppTheme.statusAttention),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;
  final IconData icon;

  const _SectionHeader({required this.title, required this.count, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$title ($count)',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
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

class _AlertTile extends StatelessWidget {
  final PantryItemWithProduct entry;
  final DateTime now;

  const _AlertTile({required this.entry, required this.now});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = entry.item;
    final expiry = item.expirationDate;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: entry.product.categoryKey,
    );
    final colors = ExpiryColors.of(urgency);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.borderHairline),
        ),
        child: InkWell(
          onTap: () => context.push('/pantry/item/${item.id}'),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ProductThumb(
                  imageUrl: entry.product.imageUrl,
                  photoPath: entry.product.photoPath,
                  categoryKey: entry.product.categoryKey,
                  size: 64,
                  borderRadius: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.product.name,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.carbonBlack,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(colors.icon, size: 19, color: colors.foreground),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              [
                                ExpiryText.status(l10n, now, expiry),
                                if (expiry != null) DateFormat('dd/MM').format(expiry),
                              ].join(' • '),
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: colors.foreground,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(AlertsScreen.locationIcon(item.location), size: 17, color: AppTheme.textSecondary),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${AlertsScreen.locationName(item.location, l10n)} • ${l10n.unitCount(item.quantity)}',
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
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
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, size: 30, color: AppTheme.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
