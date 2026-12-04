import 'package:flutter/material.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

/// Reusable modal sheet for category selection.
/// Used both for pantry filtering and for product registration/editing
/// ensuring a single, unified mental model and flow for the user.
class CategorySelectionSheet extends StatelessWidget {
  final String selectedCategoryKey;
  final ValueChanged<String> onSelected;
  final bool includeAllOption;
  final String? title;
  final String? subtitle;
  final VoidCallback? onClear;

  const CategorySelectionSheet({
    super.key,
    required this.selectedCategoryKey,
    required this.onSelected,
    this.includeAllOption = false,
    this.title,
    this.subtitle,
    this.onClear,
  });

  /// Displays the category selection sheet in a modal bottom sheet.
  static Future<void> show({
    required BuildContext context,
    required String selectedCategoryKey,
    required ValueChanged<String> onSelected,
    bool includeAllOption = false,
    String? title,
    String? subtitle,
    VoidCallback? onClear,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      builder: (ctx) => CategorySelectionSheet(
        selectedCategoryKey: selectedCategoryKey,
        onSelected: onSelected,
        includeAllOption: includeAllOption,
        title: title,
        subtitle: subtitle,
        onClear: onClear,
      ),
    );
  }

  String _labelFor(String key) {
    if (key == 'all') return 'Todos';
    return AppCategories.labelFor(key);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final effectiveTitle = title ?? (includeAllOption ? l10n.filterByCategory : l10n.categoryLabel);
    final isSelectedActive = includeAllOption ? (selectedCategoryKey != 'all') : selectedCategoryKey.isNotEmpty;

    final List<Map<String, String>> items = includeAllOption ? AppCategories.filterItems : AppCategories.selectionItems;

    return SafeArea(
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle, title and close
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppTheme.borderHairline,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    effectiveTitle,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(subtitle!, style: FormSection.helperStyle.copyWith(fontSize: 16)),
                                ],
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 28),
                          tooltip: l10n.btnCancel,
                          style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    // Filters only: what is active, and a way to clear it.
                    if (isSelectedActive && onClear != null) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ativa: ${_labelFor(selectedCategoryKey)}',
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                onClear!();
                                Navigator.pop(context);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.brandRed,
                                minimumSize: const Size(48, 48),
                              ),
                              child: const Text(
                                'Limpar',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Lista de Categorias com Scroll
              Flexible(
                child: ClipRect(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (ctx, index) {
                      final item = items[index];
                      final key = item['key']!;
                      final label = item['label']!;
                      final isSelected = selectedCategoryKey == key;
                      final icon = key == 'all' ? Icons.inventory_2_rounded : ProductThumb.getCategoryIcon(key);
                      final iconColor = key == 'all' ? theme.colorScheme.primary : ProductThumb.getCategoryColor(key);

                      // The chosen row: soft red fill, red outline, bold
                      // label and a check — never colour alone.
                      final shape = RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: isSelected ? AppTheme.brandRed : Colors.transparent, width: 2),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Semantics(
                          selected: isSelected,
                          button: true,
                          child: Material(
                            color: isSelected ? AppTheme.brandRedSoft : Colors.transparent,
                            shape: shape,
                            child: InkWell(
                              customBorder: shape,
                              onTap: () async {
                                await FeedbackService.selection();
                                onSelected(key);
                                if (context.mounted) Navigator.pop(context);
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 64),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: iconColor.withValues(alpha: 0.14),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(icon, color: iconColor, size: 24),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              label,
                                              style: TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 18,
                                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                                color: isSelected ? AppTheme.brandRed : AppTheme.textPrimary,
                                              ),
                                            ),
                                            if (key == 'all')
                                              Text(
                                                AppLocalizations.of(context).categoryShowAllSubtitle,
                                                style: FormSection.helperStyle,
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(Icons.check_circle_rounded, color: AppTheme.brandRed, size: 26),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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

/// Selector card used during registration/editing that displays the chosen category
/// and opens [CategorySelectionSheet] on tap.
class CategorySelectorCard extends StatelessWidget {
  final String categoryKey;
  final VoidCallback onTap;
  final String? label;
  final String? helperText;

  const CategorySelectorCard({super.key, required this.categoryKey, required this.onTap, this.label, this.helperText});

  @override
  Widget build(BuildContext context) {
    final category = AppCategories.get(categoryKey);
    final tile = Material(
      color: AppTheme.surfaceCardTinted,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(category.icon, color: category.color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  category.label,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  AppLocalizations.of(context).detailChange,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandRed,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (label == null) return tile;
    return FormSection(title: label!, helper: helperText, child: tile);
  }
}
