import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';

/// "Pronto!" screen (spec AC4.4). Shows exactly what was saved, so the user
/// can check it at a glance, then offers the next steps with the most common
/// one first: add another product.
class StepDoneScreen extends ConsumerWidget {
  const StepDoneScreen({super.key});

  String _locationLabel(String key, AppLocalizations l10n) {
    switch (key) {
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
    final draft = ref.watch(addProductControllerProvider);
    final name = draft.name.isNotEmpty ? draft.name : l10n.detailTitle;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ref.read(addProductControllerProvider.notifier).reset();
        context.go('/pantry');
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Spacer(),
                          Center(
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: const BoxDecoration(color: AppTheme.statusOkBg, shape: BoxShape.circle),
                              child: const Icon(Icons.check_circle_rounded, color: AppTheme.statusOk, size: 64),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              l10n.doneTitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.doneMessage(name),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 19,
                              height: 1.35,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSunken,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ProductThumb(
                                  imageUrl: draft.imageUrl,
                                  photoPath: draft.photoPath,
                                  categoryKey: draft.categoryKey,
                                  size: 64,
                                  borderRadius: 14,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      _SummaryLine(
                                        label: l10n.doneSummaryExpiry,
                                        value: draft.expirationDate != null
                                            ? DateFormat('dd/MM/yyyy').format(draft.expirationDate!)
                                            : l10n.statusNoDate,
                                      ),
                                      _SummaryLine(
                                        label: l10n.doneSummaryQuantity,
                                        value: l10n.unitCount(draft.quantity),
                                      ),
                                      _SummaryLine(
                                        label: l10n.doneSummaryWhere,
                                        value: _locationLabel(draft.location, l10n),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 20),
                          BigButton(
                            label: l10n.doneAddAnother,
                            icon: Icons.add_circle_outline,
                            onPressed: () {
                              ref.read(addProductControllerProvider.notifier).reset();
                              context.go('/add');
                            },
                          ),
                          const SizedBox(height: 10),
                          BigButton(
                            label: l10n.doneSameProduct,
                            icon: Icons.event_repeat_rounded,
                            tonal: true,
                            onPressed: () {
                              ref.read(addProductControllerProvider.notifier).resetForNewBatch();
                              context.push('/add/expiry');
                            },
                          ),
                          const SizedBox(height: 6),
                          // Leaving the flow is the least likely next step:
                          // a plain link, not a third button.
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              foregroundColor: AppTheme.textPrimary,
                            ),
                            icon: const Icon(Icons.inventory_2_outlined, size: 24),
                            label: Text(
                              l10n.btnViewPantry,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            onPressed: () {
                              ref.read(addProductControllerProvider.notifier).reset();
                              context.go('/pantry');
                            },
                          ),
                        ],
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

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w400, color: AppTheme.textSecondary),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
          ],
        ),
        style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, height: 1.35),
      ),
    );
  }
}
