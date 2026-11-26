import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/core/services/image_picker_service.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/status_badge.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';

class PantryItemDetailScreen extends ConsumerWidget {
  final int itemId;

  const PantryItemDetailScreen({
    super.key,
    required this.itemId,
  });

  String _getFullnessLabel(int fullness) {
    if (fullness >= 90) return 'Cheio (Fechado)';
    if (fullness >= 65) return 'Mais da metade';
    if (fullness >= 40) return 'Pela metade';
    if (fullness >= 20) return 'Menos da metade';
    return 'Quase acabando';
  }

  Color _getFullnessColor(int fullness) {
    if (fullness >= 75) return AppTheme.statusOk;
    if (fullness >= 50) return AppTheme.statusAttention;
    if (fullness >= 25) return AppTheme.statusUrgent;
    return AppTheme.swissRed;
  }

  Widget _buildCountdownBlock({
    required DateTime? expiry,
    required DateTime now,
    required AppLocalizations l10n,
  }) {
    if (expiry == null) {
      return Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: AppTheme.surfaceBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.all_inclusive, size: 20, color: AppTheme.textMuted),
            SizedBox(height: 2),
            Text(
              'S/ DATA',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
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
      width: 58,
      height: 58,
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
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.0,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            unitText,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: accentColor,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final itemsAsync = ref.watch(activePantryItemsProvider);
    final repo = ref.read(pantryRepositoryProvider);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: AppTheme.surfaceBackground,
      appBar: AppBar(
        title: const Text(
          'Detalhes do Produto',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w800,
            fontSize: 19,
            color: AppTheme.carbonBlack,
          ),
        ),
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        elevation: 0,
        backgroundColor: AppTheme.surfaceCard,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 24, color: AppTheme.swissRed),
            tooltip: l10n.actionRemove,
            onPressed: () => _confirmRemove(context, itemId, repo, l10n),
          ),
        ],
      ),
      body: itemsAsync.when(
        data: (items) {
          final match = items.where((it) => it.item.id == itemId).firstOrNull;
          if (match == null) {
            return Center(
              child: Text(
                'Produto não encontrado ou já consumido.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontFamily: AppTheme.fontFamily,
                  color: AppTheme.textSecondary,
                ),
              ),
            );
          }

          final item = match.item;
          final prod = match.product;
          final expiry = item.expirationDate;

          final urgency = ExpiryStatus.calculateUrgency(
            today: now,
            expirationDate: expiry,
            categoryKey: prod.categoryKey,
          );

          String statusLabel;
          if (expiry == null) {
            statusLabel = l10n.statusNoDate;
          } else {
            final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
            if (days < 0) {
              statusLabel = l10n.statusExpiredDaysAgo(-days);
            } else if (days == 0) {
              statusLabel = l10n.statusExpiresToday;
            } else if (days == 1) {
              statusLabel = l10n.statusExpiresTomorrow;
            } else {
              statusLabel = l10n.statusExpiresInDays(days);
            }
          }

          final fullness = item.fullnessPercent;
          final fullnessLabel = _getFullnessLabel(fullness);
          final fullnessColor = _getFullnessColor(fullness);
          final categoryLabel = AppCategories.labelFor(prod.categoryKey);

          return SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  children: [
                    // --- 1. HERO IDENTITY CARD ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final imgService = ref.read(imagePickerServiceProvider);
                              final photo = await imgService.pickOrTakePhoto(
                                context: context,
                                allowRemove: prod.photoPath != null,
                              );
                              if (photo != null) {
                                final repo = ref.read(pantryRepositoryProvider);
                                await repo.updateProductPhoto(prod.id, photo.isEmpty ? null : photo);
                              }
                            },
                            child: Stack(
                              children: [
                                ProductThumb(
                                  imageUrl: prod.imageUrl,
                                  photoPath: prod.photoPath,
                                  categoryKey: prod.categoryKey,
                                  size: 64,
                                  borderRadius: 8,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.carbonBlack,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(Icons.camera_alt, size: 11, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prod.name,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.carbonBlack,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      if (prod.brand != null && prod.brand!.isNotEmpty) ...[
                                        TextSpan(
                                          text: prod.brand!,
                                          style: const TextStyle(
                                            fontFamily: AppTheme.fontFamily,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                        const TextSpan(
                                          text: ' • ',
                                          style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                        ),
                                      ],
                                      TextSpan(
                                        text: categoryLabel,
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 10),
                                StatusBadge(urgency: urgency, label: statusLabel),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

// --- 2. EXPIRY COUNTDOWN CARD ---
                     Container(
                       padding: const EdgeInsets.all(16),
                       decoration: BoxDecoration(
                         color: AppTheme.surfaceCard,
                         borderRadius: BorderRadius.circular(8),
                         border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                       ),
                       child: Row(
                         children: [
                           _buildCountdownBlock(expiry: expiry, now: now, l10n: l10n),
                           const SizedBox(width: 16),
                           Expanded(
                             child: Column(
                               crossAxisAlignment: CrossAxisAlignment.start,
                               children: [
                                 Row(
                                   children: [
                                     const Text(
                                       'DATA DE VALIDADE',
                                       style: TextStyle(
                                         fontFamily: AppTheme.fontFamily,
                                         fontSize: 11,
                                         fontWeight: FontWeight.w800,
                                         letterSpacing: 0.8,
                                         color: AppTheme.textMuted,
                                       ),
                                     ),
                                     const Spacer(),
                                     IconButton(
                                       icon: const Icon(Icons.edit_calendar_outlined, size: 20, color: AppTheme.carbonBlack),
                                       tooltip: l10n.btnUpdateExpiry,
                                       constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                                       onPressed: () => _showExpirySheet(context, ref, itemId, expiry),
                                     ),
                                   ],
                                 ),
                                 const SizedBox(height: 3),
                                 Text(
                                   expiry != null
                                       ? DateFormat('dd/MM/yyyy').format(expiry)
                                       : l10n.statusNoDate,
                                   style: const TextStyle(
                                     fontFamily: AppTheme.fontFamily,
                                     fontSize: 16,
                                     fontWeight: FontWeight.w800,
                                     color: AppTheme.carbonBlack,
                                   ),
                                 ),
                                 const SizedBox(height: 2),
                                 Text(
                                   statusLabel,
                                   style: const TextStyle(
                                     fontFamily: AppTheme.fontFamily,
                                     fontSize: 13,
                                     fontWeight: FontWeight.w500,
                                     color: AppTheme.textSecondary,
                                   ),
                                   maxLines: 1,
                                   overflow: TextOverflow.ellipsis,
                                 ),
                               ],
                             ),
                           ),
                         ],
                       ),
                     ),
                    const SizedBox(height: 12),

                    // --- 2. PRECISION INVENTORY LEDGER ---
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                      ),
                      child: Column(
                        children: [
                          // Row: Quantidade
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.inventory_2_outlined, size: 18, color: AppTheme.textMuted),
                                const SizedBox(width: 10),
                                Text(
                                  l10n.quantityLabel,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${item.quantity} ${item.quantity > 1 ? l10n.unitPlural : l10n.unitSingle}${prod.quantityLabel != null && prod.quantityLabel!.isNotEmpty ? ' (${prod.quantityLabel})' : ''}',
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.carbonBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),

                          // Row: Nível de consumo & Bar
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.pie_chart_outline_rounded, size: 18, color: AppTheme.textMuted),
                                    const SizedBox(width: 10),
                                    Text(
                                      l10n.fullnessLabel,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Flexible(
                                      child: Text(
                                        fullnessLabel,
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: fullnessColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: fullness / 100.0,
                                    minHeight: 8,
                                    backgroundColor: const Color(0xFFF3F4F6),
                                    valueColor: AlwaysStoppedAnimation<Color>(fullnessColor),
                                  ),
                                ),
                                if (item.openedAt != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Aberto em: ${DateFormat('dd/MM/yyyy').format(item.openedAt!)}',
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 13,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => _showFullnessSheet(context, ref, item.id, fullness),
                                  icon: const Icon(Icons.tune, size: 18),
                                  label: Text(
                                    l10n.btnUpdateFullness,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(42),
                                    foregroundColor: AppTheme.carbonBlack,
                                    side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),

                          // Row: Preço (se cadastrado)
                          if (item.priceCents != null) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  const Icon(Icons.attach_money_rounded, size: 18, color: AppTheme.textMuted),
                                  const SizedBox(width: 10),
                                  Text(
                                    l10n.priceLabel,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    NumberFormat.simpleCurrency(locale: 'pt_BR').format(item.priceCents! / 100),
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.carbonBlack,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, thickness: 1, color: AppTheme.borderHairline),
                          ],

                          // Row: Cadastrado em
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.event_note_outlined, size: 18, color: AppTheme.textMuted),
                                const SizedBox(width: 10),
                                const Text(
                                  'Cadastrado em',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  DateFormat('dd/MM/yyyy').format(item.addedAt),
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.carbonBlack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // --- 3. STORAGE LOCATION (SWISS TABULAR SEGMENT) ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.place_outlined, size: 18, color: AppTheme.textMuted),
                              const SizedBox(width: 8),
                              Text(
                                l10n.locationLabel.toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _locationChoice(context, ref, item.id, 'pantry', l10n.locationPantry, Icons.shelves, item.location == 'pantry'),
                              const SizedBox(width: 8),
                              _locationChoice(context, ref, item.id, 'fridge', l10n.locationFridge, Icons.kitchen, item.location == 'fridge'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _locationChoice(context, ref, item.id, 'freezer', l10n.locationFreezer, Icons.ac_unit, item.location == 'freezer'),
                              const SizedBox(width: 8),
                              _locationChoice(context, ref, item.id, 'lavabo', l10n.locationLavabo, Icons.clean_hands_outlined, item.location == 'lavabo'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- 4. ACTION CENTER ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'AÇÕES DE ESTOQUE',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Add another batch
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              side: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              foregroundColor: AppTheme.carbonBlack,
                            ),
                            icon: const Icon(Icons.add_to_photos_rounded, size: 20),
                            label: const Text(
                              'Adicionar novo lote deste produto',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            onPressed: () {
                              ref.read(addProductControllerProvider.notifier).loadFromProduct(prod);
                              context.push('/add/expiry');
                            },
                          ),
                          const SizedBox(height: 10),

                          // Consume one
                          if (item.quantity > 1) ...[
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                foregroundColor: AppTheme.carbonBlack,
                              ),
                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                              label: Text(
                                '${l10n.actionUsedOne} (${item.quantity - 1} restante)',
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: () async {
                                await FeedbackService.selection();
                                final prevQty = item.quantity;
                                await repo.consumeOne(item.id);
                                if (context.mounted) {
                                  _showUndoSnackbar(
                                    context: context,
                                    message: l10n.itemRemovedUsed,
                                    undoLabel: l10n.actionUndo,
                                    onUndo: () => repo.undoStatus(item.id, previousQuantity: prevQty),
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Consumption & Discard row
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    foregroundColor: AppTheme.statusOk,
                                    side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.check_circle_outline, size: 20),
                                  label: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      l10n.actionFinished,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  onPressed: () async {
                                    await FeedbackService.selection();
                                    await repo.markFinished(item.id);
                                    if (context.mounted) {
                                      _showUndoSnackbar(
                                        context: context,
                                        message: l10n.itemRemovedUsed,
                                        undoLabel: l10n.actionUndo,
                                        onUndo: () => repo.undoStatus(item.id),
                                      );
                                      context.pop();
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    foregroundColor: AppTheme.swissRed,
                                    side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  label: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      l10n.actionDiscarded,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  onPressed: () => _confirmDiscard(context, item.id, repo, l10n),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.swissRed,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            icon: const Icon(Icons.delete_forever_outlined, size: 18),
                            label: Text(
                              l10n.actionRemove,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _confirmRemove(context, item.id, repo, l10n),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.carbonBlack)),
        error: (err, _) => Center(child: Text('Erro: $err')),
      ),
    );
  }

  Widget _locationChoice(
    BuildContext context,
    WidgetRef ref,
    int itemId,
    String key,
    String label,
    IconData icon,
    bool isSelected,
  ) {
    return Expanded(
      child: InkWell(
        onTap: isSelected
            ? null
            : () async {
                await FeedbackService.selection();
                await ref.read(pantryRepositoryProvider).updateLocation(itemId, key);
              },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.carbonBlack : AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppTheme.carbonBlack : AppTheme.borderHairline,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.carbonBlack,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullnessSheet(BuildContext context, WidgetRef ref, int itemId, int currentFullness) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderHairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Nível de Consumo',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.carbonBlack,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Quanto ainda resta no produto?',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                _fullnessTile(ctx, ref, itemId, 100, 'Cheio (100%)', 'Fechado ou quase intocado', Icons.battery_full, AppTheme.statusOk),
                _fullnessTile(ctx, ref, itemId, 75, 'Mais da metade (75%)', 'Usado poucas vezes', Icons.battery_6_bar, AppTheme.statusOk),
                _fullnessTile(ctx, ref, itemId, 50, 'Pela metade (50%)', 'Metade restante', Icons.battery_4_bar, AppTheme.statusAttention),
                _fullnessTile(ctx, ref, itemId, 25, 'Menos da metade (25%)', 'Abaixo do meio', Icons.battery_2_bar, AppTheme.statusUrgent),
                _fullnessTile(ctx, ref, itemId, 10, 'Quase acabando (10%)', 'Apenas no fundo', Icons.battery_alert, AppTheme.swissRed),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'Fechar',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.carbonBlack,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExpirySheet(
    BuildContext context,
    WidgetRef ref,
    int itemId,
    DateTime? current,
  ) {
    DateTime? selected = current;
    bool noExpiry = current == null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Future<void> pickDate() async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: ctx,
                initialDate: selected ?? now.add(const Duration(days: 30)),
                firstDate: now.subtract(const Duration(days: 365)),
                lastDate: now.add(const Duration(days: 3650)),
                helpText: 'SELECIONE A DATA DE VALIDADE',
                confirmText: 'CONFIRMAR',
                cancelText: 'CANCELAR',
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: AppTheme.carbonBlack,
                        onPrimary: Colors.white,
                        onSurface: AppTheme.carbonBlack,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setSheet(() {
                  selected = picked;
                  noExpiry = false;
                });
              }
            }

            void setPreset(Duration d) {
              final target = DateTime.now().add(d);
              setSheet(() {
                selected = target;
                noExpiry = false;
              });
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.borderHairline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'DATA DE VALIDADE',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.carbonBlack,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Quando este produto vence?',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),

                    // Presets
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _expiryPreset(ctx, setPreset, '+7 dias', const Duration(days: 7)),
                        _expiryPreset(ctx, setPreset, '+15 dias', const Duration(days: 15)),
                        _expiryPreset(ctx, setPreset, '+1 mês', const Duration(days: 30)),
                        _expiryPreset(ctx, setPreset, '+3 meses', const Duration(days: 90)),
                        _expiryPreset(ctx, setPreset, '+6 meses', const Duration(days: 180)),
                        _expiryPreset(ctx, setPreset, '+1 ano', const Duration(days: 365)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Calendar button
                    OutlinedButton.icon(
                      onPressed: pickDate,
                      icon: const Icon(Icons.calendar_month, size: 20),
                      label: Text(
                        selected != null
                            ? DateFormat('dd/MM/yyyy').format(selected!)
                            : 'Selecionar no calendário',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: AppTheme.carbonBlack,
                        side: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // No expiry checkbox
                    Material(
                      color: AppTheme.surfaceCard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                      ),
                      child: CheckboxListTile(
                        value: noExpiry,
                        activeColor: AppTheme.carbonBlack,
                        title: const Text(
                          'Este produto não tem data de validade',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        onChanged: (val) {
                          setSheet(() {
                            noExpiry = val ?? false;
                            if (noExpiry) selected = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Save
                    ElevatedButton(
                      onPressed: () async {
                        await FeedbackService.selection();
                        await ref.read(pantryRepositoryProvider).updateExpirationDate(
                              itemId,
                              noExpiry ? null : selected,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.carbonBlack,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text(
                        'Salvar data',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _expiryPreset(
    BuildContext ctx,
    void Function(Duration) setPreset,
    String label,
    Duration duration,
  ) {
    return InkWell(
      onTap: () => setPreset(duration),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.carbonBlack,
          ),
        ),
      ),
    );
  }

  Widget _fullnessTile(
    BuildContext ctx,
    WidgetRef ref,
    int itemId,
    int percent,
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () async {
          await FeedbackService.selection();
          await ref.read(pantryRepositoryProvider).updateFullness(itemId, percent);
          if (ctx.mounted) Navigator.pop(ctx);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderHairline, width: 1.0),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTheme.carbonBlack,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  void _showUndoSnackbar({
    required BuildContext context,
    required String message,
    required String undoLabel,
    required VoidCallback onUndo,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.carbonBlack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(
          label: undoLabel,
          textColor: const Color(0xFFFBBF24),
          onPressed: onUndo,
        ),
      ),
    );
  }

  Future<void> _confirmDiscard(
    BuildContext context,
    int itemId,
    PantryRepository repo,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline, color: AppTheme.swissRed, size: 24),
            const SizedBox(width: 8),
            Text(
              l10n.confirmDiscardTitle,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: AppTheme.carbonBlack,
              ),
            ),
          ],
        ),
        content: Text(
          l10n.confirmDiscardMessage,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
            color: AppTheme.textSecondary,
            height: 1.35,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l10n.btnCancel,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                color: AppTheme.carbonBlack,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.swissRed,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.btnDiscard,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await FeedbackService.warning();
      await repo.markDiscarded(itemId);
      if (context.mounted) {
        _showUndoSnackbar(
          context: context,
          message: l10n.itemRemovedDiscarded,
          undoLabel: l10n.actionUndo,
          onUndo: () => repo.undoStatus(itemId),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/pantry');
        }
      }
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    int itemId,
    PantryRepository repo,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Text(
          l10n.confirmRemoveTitle,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w800,
            color: AppTheme.carbonBlack,
          ),
        ),
        content: Text(
          l10n.confirmRemoveMessage,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
            color: AppTheme.textSecondary,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l10n.btnCancel,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                color: AppTheme.carbonBlack,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.swissRed,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.actionRemove,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await FeedbackService.warning();
      await repo.softDeleteItem(itemId);
      if (context.mounted) {
        _showUndoSnackbar(
          context: context,
          message: l10n.itemRemovedSuccess,
          undoLabel: l10n.actionUndo,
          onUndo: () => repo.undoStatus(itemId),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/pantry');
        }
      }
    }
  }
}
