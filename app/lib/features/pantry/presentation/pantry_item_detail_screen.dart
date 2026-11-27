import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/services/image_picker_service.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/core/widgets/big_date_picker.dart';
import 'package:dispensa_livre/core/widgets/confirm_dialog.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/status_badge.dart';
import 'package:dispensa_livre/core/widgets/undo_snackbar.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

/// Product page (spec US5). The three everyday answers — "Usei 1", "Acabou",
/// "Joguei fora" — live in a bar that is always visible at the bottom, so
/// they never require scrolling. Everything else (date, quantity, place,
/// how much is left) is editable in place with big controls.
class PantryItemDetailScreen extends ConsumerWidget {
  final int itemId;

  const PantryItemDetailScreen({
    super.key,
    required this.itemId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final itemsAsync = ref.watch(allActivePantryItemsStreamProvider);
    final now = ref.watch(clockProvider).now();

    final match = itemsAsync.asData?.value.where((it) => it.item.id == itemId).firstOrNull;

    return Scaffold(
      backgroundColor: AppTheme.surfaceSunken,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceCard,
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        title: Text(
          l10n.detailTitle,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            color: AppTheme.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
        ),
      ),
      bottomNavigationBar: match == null ? null : _ActionBar(entry: match),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.carbonBlack)),
        error: (err, _) => _Message(text: l10n.loadError),
        data: (_) {
          if (match == null) return _Message(text: l10n.detailNotFound);
          return _DetailBody(entry: match, now: now);
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 18,
            color: AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  final PantryItemWithProduct entry;
  final DateTime now;

  const _DetailBody({required this.entry, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = entry.item;
    final prod = entry.product;
    final expiry = item.expirationDate;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: prod.categoryKey,
    );
    final statusLabel = ExpiryText.status(l10n, now, expiry);
    final repo = ref.read(pantryRepositoryProvider);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // 1. Who is this product?
              _Section(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        ProductThumb(
                          imageUrl: prod.imageUrl,
                          photoPath: prod.photoPath,
                          categoryKey: prod.categoryKey,
                          size: 88,
                          borderRadius: 16,
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(88, 48),
                            foregroundColor: AppTheme.textPrimary,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          icon: const Icon(Icons.photo_camera_outlined, size: 18),
                          label: Text(
                            l10n.detailChangePhoto,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () async {
                            final photo = await ref.read(imagePickerServiceProvider).pickOrTakePhoto(
                                  context: context,
                                  allowRemove: prod.photoPath != null,
                                );
                            if (photo != null) {
                              await repo.updateProductPhoto(prod.id, photo.isEmpty ? null : photo);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              prod.name,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              if (prod.brand != null && prod.brand!.trim().isNotEmpty) prod.brand!.trim(),
                              AppCategories.labelFor(prod.categoryKey),
                            ].join(' • '),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          StatusBadge(urgency: urgency, label: statusLabel, large: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Expiry date — the whole card is one big tap target.
              _Section(
                padding: EdgeInsets.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _showExpirySheet(context, ref, item.id, expiry, now),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        ExpiryCountdown(expiry: expiry, now: now, categoryKey: prod.categoryKey),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label(l10n.detailExpiryTitle),
                              const SizedBox(height: 2),
                              Text(
                                expiry != null ? dateFmt.format(expiry) : l10n.statusNoDate,
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _ChangePill(label: l10n.detailChange),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Quantity with big − / + (spec AC5.4).
              _Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Label(l10n.detailQuantityTitle),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _StepperButton(
                          icon: Icons.remove_rounded,
                          tooltip: l10n.decreaseQuantity,
                          onPressed: item.quantity > 1
                              ? () {
                                  FeedbackService.selection();
                                  repo.updateQuantity(item.id, item.quantity - 1);
                                }
                              : null,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.textPrimary,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                [
                                  item.quantity == 1 ? l10n.unitSingle : l10n.unitPlural,
                                  if (prod.quantityLabel != null && prod.quantityLabel!.trim().isNotEmpty)
                                    prod.quantityLabel!.trim(),
                                ].join(' • '),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _StepperButton(
                          icon: Icons.add_rounded,
                          tooltip: l10n.increaseQuantity,
                          onPressed: item.quantity < 999
                              ? () {
                                  FeedbackService.selection();
                                  repo.updateQuantity(item.id, item.quantity + 1);
                                }
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Where it is stored.
              _Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Label(l10n.detailWhereStored),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _LocationTile(itemId: item.id, keyName: 'pantry', label: l10n.locationPantry, icon: Icons.shelves, current: item.location),
                        const SizedBox(width: 10),
                        _LocationTile(itemId: item.id, keyName: 'fridge', label: l10n.locationFridge, icon: Icons.kitchen, current: item.location),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _LocationTile(itemId: item.id, keyName: 'freezer', label: l10n.locationFreezer, icon: Icons.ac_unit, current: item.location),
                        const SizedBox(width: 10),
                        _LocationTile(itemId: item.id, keyName: 'lavabo', label: l10n.locationLavabo, icon: Icons.clean_hands_outlined, current: item.location),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 5. How much is left of an opened package.
              _FullnessSection(itemId: item.id, fullness: item.fullnessPercent, openedAt: item.openedAt),
              const SizedBox(height: 12),

              // 6. Reference info.
              _Section(
                child: Column(
                  children: [
                    if (item.priceCents != null) ...[
                      _InfoRow(
                        icon: Icons.payments_outlined,
                        label: l10n.detailPricePaid,
                        value: NumberFormat.simpleCurrency(locale: 'pt_BR').format(item.priceCents! / 100),
                      ),
                      const Divider(height: 24),
                    ],
                    _InfoRow(
                      icon: Icons.event_note_outlined,
                      label: l10n.detailAddedOn,
                      value: dateFmt.format(item.addedAt),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 7. Same product, new purchase with another date.
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  foregroundColor: AppTheme.textPrimary,
                  backgroundColor: AppTheme.surfaceCard,
                  side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 24),
                label: Text(
                  l10n.batchAddAnotherLong,
                  style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 17, fontWeight: FontWeight.w800),
                ),
                onPressed: () {
                  ref.read(addProductControllerProvider.notifier).loadFromProduct(prod);
                  context.push('/add/expiry');
                },
              ),
              const SizedBox(height: 8),

              // 8. Typo / wrong product: remove without counting as waste.
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: AppTheme.statusExpired,
                ),
                icon: const Icon(Icons.delete_forever_outlined, size: 22),
                label: Text(
                  l10n.detailDeleteMistake,
                  style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                onPressed: () => _confirmRemove(context, ref, entry),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, WidgetRef ref, PantryItemWithProduct entry) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.confirmRemoveTitle,
      message: l10n.confirmRemoveMessage,
      confirmLabel: l10n.actionRemove,
      icon: Icons.delete_forever_outlined,
    );
    if (!ok || !context.mounted) return;
    final undo = UndoBar.of(context);
    final leave = _leaver(context);
    final repo = ref.read(pantryRepositoryProvider);
    await FeedbackService.warning();
    await repo.softDeleteItem(entry.item.id);
    undo.show(
      message: l10n.itemRemovedSuccess,
      onUndo: () => repo.undoStatus(entry.item.id),
    );
    leave();
  }
}

/// Returns a callback that closes this page, resolved while [context] is
/// still mounted so it keeps working after the page rebuilds.
VoidCallback _leaver(BuildContext context) {
  final router = GoRouter.of(context);
  return () {
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/pantry');
    }
  };
}

/// Bottom bar with the three answers from spec AC5.2. Always on screen.
class _ActionBar extends ConsumerWidget {
  final PantryItemWithProduct entry;
  const _ActionBar({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(top: BorderSide(color: AppTheme.borderHairline)),
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.detailActionsHint,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _ActionButton(
                    icon: Icons.remove_circle_outline_rounded,
                    label: l10n.actionUsedOne,
                    color: AppTheme.textPrimary,
                    background: AppTheme.surfaceCardTinted,
                    onPressed: () => _usedOne(context, ref),
                  ),
                  const SizedBox(width: 10),
                  _ActionButton(
                    icon: Icons.check_circle_outline_rounded,
                    label: l10n.actionFinished,
                    color: AppTheme.statusOk,
                    background: AppTheme.statusOkBg,
                    onPressed: () => _finished(context, ref),
                  ),
                  const SizedBox(width: 10),
                  _ActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: l10n.actionDiscarded,
                    color: AppTheme.statusExpired,
                    background: AppTheme.statusExpiredBg,
                    onPressed: () => _discard(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Each action grabs the undo bar and the way back *before* the database
  // write: the write makes this bar (and possibly the page body) rebuild
  // without the item, so `context` may be gone by the time it completes.

  Future<void> _usedOne(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final undo = UndoBar.of(context);
    final leave = _leaver(context);
    final repo = ref.read(pantryRepositoryProvider);
    final itemId = entry.item.id;
    final prevQty = entry.item.quantity;
    await FeedbackService.success();
    await repo.consumeOne(itemId);
    undo.show(
      message: l10n.usedOneRemaining(prevQty - 1),
      onUndo: () => repo.undoStatus(itemId, previousQuantity: prevQty, removeLastEvent: true),
    );
    // The last unit was used: the product left the pantry.
    if (prevQty <= 1) leave();
  }

  Future<void> _finished(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final undo = UndoBar.of(context);
    final leave = _leaver(context);
    final repo = ref.read(pantryRepositoryProvider);
    final itemId = entry.item.id;
    await FeedbackService.success();
    await repo.markFinished(itemId);
    undo.show(
      message: l10n.finishedDone(entry.product.name),
      onUndo: () => repo.undoStatus(itemId, removeLastEvent: true),
    );
    leave();
  }

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDialog(
      context,
      title: l10n.confirmDiscardTitle,
      message: l10n.confirmDiscardMessage,
      confirmLabel: l10n.btnDiscard,
    );
    if (!ok || !context.mounted) return;
    final undo = UndoBar.of(context);
    final leave = _leaver(context);
    final repo = ref.read(pantryRepositoryProvider);
    final itemId = entry.item.id;
    await FeedbackService.warning();
    await repo.markDiscarded(itemId);
    undo.show(
      message: l10n.discardedDone(entry.product.name),
      onUndo: () => repo.undoStatus(itemId, removeLastEvent: true),
    );
    leave();
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 28, color: color),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _Section({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: child,
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppTheme.textSecondary,
      ),
    );
  }
}

class _ChangePill extends StatelessWidget {
  final String label;
  const _ChangePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCardTinted,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.edit_calendar_outlined, size: 20, color: AppTheme.textPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepperButton({required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 32,
      style: IconButton.styleFrom(
        minimumSize: const Size(64, 64),
        backgroundColor: AppTheme.surfaceCardTinted,
        foregroundColor: AppTheme.textPrimary,
        disabledForegroundColor: AppTheme.textMuted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: Icon(icon),
    );
  }
}

class _LocationTile extends ConsumerWidget {
  final int itemId;
  final String keyName;
  final String label;
  final IconData icon;
  final String current;

  const _LocationTile({
    required this.itemId,
    required this.keyName,
    required this.label,
    required this.icon,
    required this.current,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = current == keyName;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? AppTheme.carbonBlack : AppTheme.surfaceCardTinted,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: selected
                ? null
                : () async {
                    await FeedbackService.selection();
                    await ref.read(pantryRepositoryProvider).updateLocation(itemId, keyName);
                  },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: selected ? Colors.white : AppTheme.textSecondary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppTheme.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _FullnessOption {
  final int percent;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  const _FullnessOption(this.percent, this.title, this.subtitle, this.icon, this.color);
}

List<_FullnessOption> _fullnessOptions(AppLocalizations l10n) => [
      _FullnessOption(100, l10n.fullness100, l10n.fullnessFullDesc, Icons.battery_full_rounded, AppTheme.statusOk),
      _FullnessOption(75, l10n.fullness75, l10n.fullnessMoreThanHalfDesc, Icons.battery_5_bar_rounded, AppTheme.statusOk),
      _FullnessOption(50, l10n.fullness50, l10n.fullnessHalfDesc, Icons.battery_3_bar_rounded, AppTheme.statusAttention),
      _FullnessOption(25, l10n.fullness25, l10n.fullnessLessThanHalfDesc, Icons.battery_2_bar_rounded, AppTheme.statusUrgent),
      _FullnessOption(10, l10n.fullness10, l10n.fullnessAlmostEmptyDesc, Icons.battery_alert_rounded, AppTheme.statusExpired),
    ];

_FullnessOption _closestFullness(AppLocalizations l10n, int percent) {
  final options = _fullnessOptions(l10n);
  return options.firstWhere((o) => percent >= o.percent, orElse: () => options.last);
}

class _FullnessSection extends ConsumerWidget {
  final int itemId;
  final int fullness;
  final DateTime? openedAt;

  const _FullnessSection({required this.itemId, required this.fullness, this.openedAt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = _closestFullness(l10n, fullness);

    return _Section(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showFullnessSheet(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _Label(l10n.detailHowMuchLeft)),
                  _ChangePillPlain(label: l10n.detailChange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(current.icon, color: current.color, size: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      current.title,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: current.color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: fullness / 100.0,
                  minHeight: 12,
                  backgroundColor: AppTheme.surfaceCardTinted,
                  valueColor: AlwaysStoppedAnimation<Color>(current.color),
                ),
              ),
              if (openedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.detailOpenedOn(DateFormat('dd/MM/yyyy').format(openedAt!)),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showFullnessSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.detailHowMuchLeft,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              for (final o in _fullnessOptions(l10n))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: o.percent == _closestFullness(l10n, fullness).percent
                        ? AppTheme.surfaceCardTinted
                        : AppTheme.surfaceCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        await FeedbackService.selection();
                        await ref.read(pantryRepositoryProvider).updateFullness(itemId, o.percent);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 64),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Icon(o.icon, color: o.color, size: 28),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      o.title,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      o.subtitle,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15,
                                        color: AppTheme.textSecondary,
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
                  ),
                ),
              const SizedBox(height: 4),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  l10n.btnClose,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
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

class _ChangePillPlain extends StatelessWidget {
  final String label;
  const _ChangePillPlain({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.surfaceCardTinted,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}

/// Big, keyboard-free expiry editor shared by the detail page.
void _showExpirySheet(
  BuildContext context,
  WidgetRef ref,
  int itemId,
  DateTime? current,
  DateTime now,
) {
  final l10n = AppLocalizations.of(context);
  final today = DateTime(now.year, now.month, now.day);
  DateTime value = current ?? today;
  bool noExpiry = current == null;
  bool touched = current != null;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final canSave = noExpiry || touched;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.expiryEditTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                BigDatePicker(
                  value: value,
                  isPlaceholder: !touched || noExpiry,
                  enabled: !noExpiry,
                  onChanged: (d) => setSheet(() {
                    value = d;
                    touched = true;
                  }),
                ),
                if (touched && !noExpiry) ...[
                  const SizedBox(height: 10),
                  Text(
                    ExpiryText.relative(l10n, now, value),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _Label(l10n.datePickerQuickTitle),
                const SizedBox(height: 10),
                DatePresetChips(
                  today: today,
                  onSelected: (d) => setSheet(() {
                    value = d;
                    touched = true;
                    noExpiry = false;
                  }),
                ),
                const SizedBox(height: 14),
                Material(
                  color: AppTheme.surfaceCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
                  ),
                  child: CheckboxListTile(
                    value: noExpiry,
                    activeColor: AppTheme.carbonBlack,
                    minTileHeight: 60,
                    title: Text(
                      l10n.expiryNoDate,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    onChanged: (val) => setSheet(() => noExpiry = val ?? false),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: canSave
                      ? () async {
                          await FeedbackService.success();
                          await ref.read(pantryRepositoryProvider).updateExpirationDate(
                                itemId,
                                noExpiry ? null : value,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    l10n.saveDate,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
