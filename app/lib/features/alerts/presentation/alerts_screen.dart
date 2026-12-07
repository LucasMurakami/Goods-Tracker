import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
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
    final enabledPantries = ref.watch(effectiveAlertPantriesProvider);
    final itemsAsync = ref.watch(alertEligiblePantryItemsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceCard,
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

          if (enabledPantries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_off_outlined, size: 56, color: AppTheme.textMuted),
                    const SizedBox(height: 16),
                    const Text(
                      'Avisos desativados',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.carbonBlack,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Você desativou os avisos para todas as despensas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Abrir configurações'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (expired.isEmpty && urgent.isEmpty && attention.isEmpty) {
            return _EmptyAlerts(l10n: l10n);
          }

          List<Widget> group(String title, ExpiryUrgency urgency, List<PantryItemWithProduct> list) => [
            const SectionBand(),
            _SectionHeader(title: title, count: list.length, colors: ExpiryColors.of(urgency)),
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, indent: 92, color: AppTheme.borderHairline),
              _AlertTile(entry: list[i], now: now),
            ],
          ];

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 32),
                children: [
                  _Summary(expired: expired.length, urgent: urgent.length, attention: attention.length, l10n: l10n),
                  if (expired.isNotEmpty) ...group(l10n.alertsGroupExpired, ExpiryUrgency.expired, expired),
                  if (urgent.isNotEmpty) ...group(l10n.alertsGroupUrgent, ExpiryUrgency.urgent, urgent),
                  if (attention.isNotEmpty) ...group(l10n.alertsGroupAttention, ExpiryUrgency.attention, attention),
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

  const _Summary({required this.expired, required this.urgent, required this.attention, required this.l10n});

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int count, ExpiryUrgency urgency) {
      final colors = ExpiryColors.of(urgency);
      final active = count > 0;
      return Expanded(
        child: Semantics(
          label: '$count $label',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: BoxDecoration(
              color: active ? colors.background : AppTheme.surfaceSunken,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: active ? colors.foreground : AppTheme.textMuted,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: active ? colors.foreground : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          tile(l10n.alertsCountExpired, expired, ExpiryUrgency.expired),
          const SizedBox(width: 8),
          tile(l10n.alertsCountUrgent, urgent, ExpiryUrgency.urgent),
          const SizedBox(width: 8),
          tile(l10n.alertsCountAttention, attention, ExpiryUrgency.attention),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final ExpiryColors colors;

  const _SectionHeader({required this.title, required this.count, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Semantics(
        header: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(colors.icon, color: colors.foreground, size: 26),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$title ($count)',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends ConsumerWidget {
  final PantryItemWithProduct entry;
  final DateTime now;

  const _AlertTile({required this.entry, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final family = ref.watch(familyPantryStreamProvider).value;
    final item = entry.item;
    final expiry = item.expirationDate;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: entry.product.categoryKey,
    );
    final colors = ExpiryColors.of(urgency);

    return Material(
      color: AppTheme.surfaceCard,
      child: InkWell(
        onTap: () => context.push('/pantry/item/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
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
                    if (family != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.pantryId == 'personal'
                              ? Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                              : Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.pantryId == 'personal'
                              ? 'Pessoal'
                              : (ref.watch(familyPantriesStreamProvider).asData?.value ?? const [])
                                      .where((f) => f.id == item.pantryId)
                                      .map((f) => f.name)
                                      .firstOrNull ??
                                  'Família',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: item.pantryId == 'personal'
                                ? AppTheme.textSecondary
                                : Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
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
                              fontWeight: FontWeight.w400,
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
    );
  }
}
