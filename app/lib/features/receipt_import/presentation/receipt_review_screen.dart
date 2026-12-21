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
import 'package:dispensa_livre/core/widgets/confirm_dialog.dart';
import 'package:dispensa_livre/core/widgets/expiry_picker_sheet.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/undo_snackbar.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/presentation/category_selection_sheet.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/receipt_import/data/receipt_fetcher.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt_item_draft.dart';
import 'package:dispensa_livre/features/receipt_import/presentation/receipt_import_controller.dart';

final _money = NumberFormat.simpleCurrency(locale: 'pt_BR');
final _date = DateFormat('dd/MM/yyyy');

/// The receipt as a shopping bag: every product already ticked, each one
/// editable, and one red bar at the bottom that puts them all in the pantry.
class ReceiptReviewScreen extends ConsumerStatefulWidget {
  const ReceiptReviewScreen({super.key});

  @override
  ConsumerState<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends ConsumerState<ReceiptReviewScreen> {
  bool _saving = false;

  Future<void> _leave() async {
    final state = ref.read(receiptImportControllerProvider);
    final l10n = AppLocalizations.of(context);
    if (state.phase == ReceiptImportPhase.ready && state.includedCount > 0) {
      final ok = await showConfirmDialog(
        context,
        title: l10n.receiptLeaveTitle,
        message: l10n.receiptLeaveMessage,
        confirmLabel: l10n.receiptLeaveConfirm,
        icon: Icons.receipt_long_rounded,
      );
      if (!ok || !mounted) return;
    }
    ref.read(receiptImportControllerProvider.notifier).reset();
    if (mounted) AppBackButton.goBack(context, fallbackRoute: '/add');
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final undo = UndoBar.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final ids = await ref.read(receiptImportControllerProvider.notifier).save();
      await FeedbackService.success();
      if (!mounted) return;
      ref.read(receiptImportControllerProvider.notifier).reset();
      final repo = ref.read(pantryRepositoryProvider);
      context.go('/pantry');
      undo.show(message: l10n.receiptSaved(ids.length), onUndo: () => repo.bulkSoftDelete(ids));
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.receiptSaveError)));
    }
  }

  Future<void> _edit(int index, ReceiptItemDraft item) async {
    final updated = await showModalBottomSheet<ReceiptItemDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReceiptItemSheet(item: item),
    );
    if (updated != null) {
      ref.read(receiptImportControllerProvider.notifier).update(index, updated.copyWith(include: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(receiptImportControllerProvider);
    final isReady = state.phase == ReceiptImportPhase.ready;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: AppBackButton(onPressed: _leave),
          centerTitle: true,
          title: Text(
            l10n.receiptReviewTitle,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
        ),
        bottomNavigationBar: isReady
            ? CheckoutBar(
                count: state.includedCount,
                label: state.includedCount > 0 ? l10n.receiptSaveShort : l10n.receiptSaveButton(0),
                semanticLabel: l10n.receiptSaveButton(state.includedCount),
                trailing: state.includedTotalCents > 0 ? _money.format(state.includedTotalCents / 100) : null,
                busy: _saving,
                onPressed: state.includedCount > 0 ? _save : null,
              )
            : null,
        body: switch (state.phase) {
          ReceiptImportPhase.ready => _buildList(context, state, l10n),
          ReceiptImportPhase.error => _ErrorView(error: state.error ?? ReceiptFetchError.unreadable),
          _ => const _LoadingView(),
        },
      ),
    );
  }

  Widget _buildList(BuildContext context, ReceiptImportState state, AppLocalizations l10n) {
    final receipt = state.receipt!;
    final now = ref.watch(clockProvider).now();
    final allIncluded = state.includedCount == state.items.length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: AppTheme.brandRedSoft, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.receipt_long_rounded, color: AppTheme.brandRed, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _storeName(receipt.storeName) ?? l10n.receiptStoreUnknown,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (receipt.issuedAt != null) _date.format(receipt.issuedAt!),
                          l10n.receiptProductsCount(state.items.length),
                        ].join(' · '),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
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
        const SliverToBoxAdapter(child: SectionBand()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 2,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    l10n.receiptReviewHint,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    FeedbackService.selection();
                    ref.read(receiptImportControllerProvider.notifier).setAllIncluded(!allIncluded);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.brandRed,
                    minimumSize: const Size(48, 48),
                    // Lines up with the hint when it drops to its own line.
                    padding: const EdgeInsets.only(right: 8),
                  ),
                  child: Text(
                    allIncluded ? l10n.bulkDeselectAll : l10n.bulkSelectAll,
                    style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.separated(
          itemCount: state.items.length,
          separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
          itemBuilder: (context, index) {
            final item = state.items[index];
            return _ReceiptRow(
              item: item,
              now: now,
              onToggle: () {
                FeedbackService.selection();
                ref.read(receiptImportControllerProvider.notifier).toggle(index);
              },
              onEdit: () => _edit(index, item),
              onExpiry: () => showExpiryPickerSheet(
                context,
                current: item.expirationDate,
                now: now,
                onSave: (date) async {
                  final current = ref.read(receiptImportControllerProvider).items[index];
                  ref
                      .read(receiptImportControllerProvider.notifier)
                      .update(
                        index,
                        date == null
                            ? current.copyWith(clearExpirationDate: true)
                            : current.copyWith(expirationDate: date),
                      );
                },
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  /// Store names come in capitals ("SUPERMERCADO BOM PRECO LTDA"): show them
  /// in title case, without the company suffix.
  static String? _storeName(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final cleaned = raw
        .replaceAll(RegExp(r'\b(LTDA|EIRELI|S/?A|ME|EPP)\.?\s*$', caseSensitive: false), '')
        .trim()
        .replaceAll(RegExp(r'[\s,-]+$'), '');
    return cleaned
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((w) => w.length <= 2 && w != 'sa' ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

class _ReceiptRow extends StatelessWidget {
  final ReceiptItemDraft item;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onExpiry;

  const _ReceiptRow({
    required this.item,
    required this.now,
    required this.onToggle,
    required this.onEdit,
    required this.onExpiry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final included = item.include;
    final meta = [
      if (item.line.isMeasured) item.quantityLabel ?? l10n.unitCount(1) else l10n.unitCount(item.quantity),
      if (!item.line.isMeasured && item.quantityLabel != null) item.quantityLabel!,
    ].join(' · ');
    final total = item.lineTotalCents;

    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              checked: included,
              label: l10n.receiptIncludeLabel(item.name),
              excludeSemantics: true,
              child: InkResponse(
                onTap: onToggle,
                radius: 28,
                child: SizedBox(
                  width: 52,
                  height: 64,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: included ? AppTheme.brandRed : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: included ? AppTheme.brandRed : AppTheme.textMuted, width: 2),
                      ),
                      child: included ? const Icon(Icons.check_rounded, size: 20, color: Colors.white) : null,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity: included ? 1 : 0.45,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: ProductThumb(
                        imageUrl: item.imageUrl,
                        photoPath: item.photoPath,
                        categoryKey: item.categoryKey,
                        size: 56,
                        borderRadius: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name gets the whole width; price sits under it,
                          // like a delivery app's menu item.
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            meta,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: AppTheme.textSecondary,
                              height: 1.35,
                            ),
                          ),
                          if (total != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _money.format(total / 100),
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              MetaTag(
                                icon: StorageLocations.icon(item.location),
                                label: StorageLocations.label(l10n, item.location),
                                onTap: included ? onEdit : null,
                              ),
                              item.expirationDate == null
                                  ? MetaTag(
                                      icon: Icons.event_outlined,
                                      label: l10n.receiptSetExpiry,
                                      foreground: AppTheme.brandRed,
                                      background: AppTheme.brandRedSoft,
                                      onTap: included ? onExpiry : null,
                                    )
                                  : MetaTag(
                                      icon: Icons.event_available_rounded,
                                      label: l10n.receiptExpiryOn(_date.format(item.expirationDate!)),
                                      foreground: AppTheme.statusOk,
                                      background: AppTheme.statusOkBg,
                                      onTap: included ? onExpiry : null,
                                    ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: AppTheme.brandRedSoft, borderRadius: BorderRadius.circular(16)),
                child: const Padding(
                  padding: EdgeInsets.all(15),
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.brandRed),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.receiptLoadingTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.receiptLoadingBody,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SectionBand(),
        for (var i = 0; i < 6; i++) const _SkeletonRow(),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: AppTheme.surfaceCardTinted, borderRadius: BorderRadius.circular(6)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(28, 28),
          const SizedBox(width: 20),
          bar(60, 60),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(double.infinity, 16),
                const SizedBox(height: 8),
                bar(120, 14),
                const SizedBox(height: 10),
                bar(160, 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends ConsumerWidget {
  final ReceiptFetchError error;

  const _ErrorView({required this.error});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isNetwork = error == ReceiptFetchError.network;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: AppTheme.brandRedSoft, shape: BoxShape.circle),
                child: Icon(
                  isNetwork ? Icons.wifi_off_rounded : Icons.receipt_long_rounded,
                  size: 44,
                  color: AppTheme.brandRed,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isNetwork ? l10n.receiptErrorNetworkTitle : l10n.receiptErrorUnreadableTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isNetwork ? l10n.receiptErrorNetworkBody : l10n.receiptErrorUnreadableBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 17,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const Spacer(flex: 2),
            FilledButton.icon(
              onPressed: () {
                ref.read(receiptImportControllerProvider.notifier).reset();
                AppBackButton.goBack(context, fallbackRoute: '/add/receipt');
              },
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: Text(l10n.btnRetry),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                ref.read(receiptImportControllerProvider.notifier).reset();
                context.go('/add');
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.receiptAddOneByOne),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Edit one receipt product: name, how many, category, place, expiry.
class _ReceiptItemSheet extends ConsumerStatefulWidget {
  final ReceiptItemDraft item;

  const _ReceiptItemSheet({required this.item});

  @override
  ConsumerState<_ReceiptItemSheet> createState() => _ReceiptItemSheetState();
}

class _ReceiptItemSheetState extends ConsumerState<_ReceiptItemSheet> {
  late ReceiptItemDraft _draft = widget.item;
  late final TextEditingController _name = TextEditingController(text: widget.item.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    Navigator.pop(context, _draft.copyWith(name: name.isEmpty ? _draft.name : name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final cat = AppCategories.get(_draft.categoryKey);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppTheme.textPrimary,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.receiptEditTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.receiptPrintedAs(_draft.line.description),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          ProductThumb(
                            imageUrl: _draft.imageUrl,
                            photoPath: _draft.photoPath,
                            categoryKey: _draft.categoryKey,
                            size: 64,
                            borderRadius: 14,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final photo = await ref.read(imagePickerServiceProvider).pickOrTakePhoto(
                                      context: context,
                                      allowRemove: _draft.photoPath != null,
                                    );
                                if (photo != null && mounted) {
                                  setState(() {
                                    _draft = photo.isEmpty
                                        ? _draft.copyWith(clearPhotoPath: true)
                                        : _draft.copyWith(photoPath: photo);
                                  });
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 52),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.photo_camera_outlined, size: 22),
                              label: Text(
                                _draft.photoPath != null ? l10n.detailChangePhoto : 'Tirar ou escolher foto',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      label(l10n.receiptEditName),
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (!_draft.line.isMeasured) ...[
                        label(l10n.quantityLabel),
                        _Stepper(
                          value: _draft.quantity,
                          caption: l10n.unitCount(_draft.quantity).replaceFirst(RegExp(r'^\d+\s*'), ''),
                          onChanged: (v) => setState(() => _draft = _draft.copyWith(quantity: v)),
                        ),
                      ],
                      label(l10n.categoryLabel),
                      Material(
                        color: AppTheme.surfaceCardTinted,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => CategorySelectionSheet.show(
                            context: context,
                            selectedCategoryKey: _draft.categoryKey,
                            onSelected: (key) => setState(() {
                              _draft = _draft.copyWith(
                                categoryKey: key,
                                location: AppCategories.defaultLocationFor(key),
                              );
                            }),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 60),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Row(
                                children: [
                                  Icon(cat.icon, color: cat.color, size: 26),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      cat.label,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      label(l10n.locationLabel),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 2.9,
                        children: [
                          for (final key in StorageLocations.keys)
                            _PlaceOption(
                              icon: StorageLocations.icon(key),
                              label: StorageLocations.label(l10n, key),
                              selected: _draft.location == key,
                              onTap: () {
                                FeedbackService.selection();
                                setState(() => _draft = _draft.copyWith(location: key));
                              },
                            ),
                        ],
                      ),
                      label(l10n.detailExpiryTitle),
                      Material(
                        color: _draft.expirationDate == null ? AppTheme.brandRedSoft : AppTheme.statusOkBg,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => showExpiryPickerSheet(
                            context,
                            current: _draft.expirationDate,
                            now: now,
                            onSave: (date) async => setState(() {
                              _draft = date == null
                                  ? _draft.copyWith(clearExpirationDate: true)
                                  : _draft.copyWith(expirationDate: date);
                            }),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 60),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    _draft.expirationDate == null
                                        ? Icons.event_outlined
                                        : Icons.event_available_rounded,
                                    color: _draft.expirationDate == null ? AppTheme.brandRed : AppTheme.statusOk,
                                    size: 26,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _draft.expirationDate == null
                                          ? l10n.receiptSetExpiry
                                          : l10n.receiptExpiryOn(_date.format(_draft.expirationDate!)),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: _draft.expirationDate == null ? AppTheme.brandRed : AppTheme.statusOk,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: _draft.expirationDate == null ? AppTheme.brandRed : AppTheme.statusOk,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: FilledButton(
                  onPressed: _done,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
                  child: Text(l10n.receiptEditDone, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PlaceOption({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppTheme.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppTheme.carbonBlack : AppTheme.surfaceCardTinted,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fg, size: 22),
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
                    color: fg,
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

class _Stepper extends StatelessWidget {
  final int value;
  final String caption;
  final ValueChanged<int> onChanged;

  const _Stepper({required this.value, required this.caption, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) => IconButton.filledTonal(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 28),
      style: IconButton.styleFrom(
        minimumSize: const Size(60, 60),
        backgroundColor: AppTheme.surfaceCardTinted,
        foregroundColor: AppTheme.brandRed,
        disabledForegroundColor: AppTheme.textMuted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    return Row(
      children: [
        button(Icons.remove_rounded, l10n.decreaseQuantity, value > 1 ? () => onChanged(value - 1) : null),
        Expanded(
          child: Column(
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                caption,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        button(Icons.add_rounded, l10n.increaseQuantity, value < 999 ? () => onChanged(value + 1) : null),
      ],
    );
  }
}
