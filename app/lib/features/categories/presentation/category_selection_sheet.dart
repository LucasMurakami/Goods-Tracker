import 'package:flutter/material.dart';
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
    final isSelectedActive = includeAllOption
        ? (selectedCategoryKey != 'all')
        : selectedCategoryKey.isNotEmpty;

    final List<Map<String, String>> items = includeAllOption
        ? AppCategories.filterItems
        : AppCategories.selectionItems;

    return SafeArea(
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Drag Handle & Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.tune_rounded, color: theme.colorScheme.primary, size: 28),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                effectiveTitle,
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.carbonBlack,
                                ),
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 14,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 24),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    if (isSelectedActive) ...[
                      const SizedBox(height: 10),
                      // Categoria Selecionada Fixa no Topo
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.primary, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              ProductThumb.getCategoryIcon(selectedCategoryKey),
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                includeAllOption
                                    ? 'Ativa: ${_labelFor(selectedCategoryKey)}'
                                    : 'Selecionada: ${_labelFor(selectedCategoryKey)}',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            if (onClear != null)
                              TextButton(
                                onPressed: () {
                                  onClear!();
                                  Navigator.pop(context);
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: const Size(0, 32),
                                ),
                                child: const Text(
                                  'Limpar',
                                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),

              // Lista de Categorias com Scroll
              Flexible(
                child: ClipRect(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (ctx, index) {
                      final item = items[index];
                      final key = item['key']!;
                      final label = item['label']!;
                      final isSelected = selectedCategoryKey == key;
                      final icon = key == 'all'
                          ? Icons.inventory_2_rounded
                          : ProductThumb.getCategoryIcon(key);
                      final iconColor = key == 'all'
                          ? theme.colorScheme.primary
                          : ProductThumb.getCategoryColor(key);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: isSelected
                              ? theme.colorScheme.primary.withValues(alpha: 0.1)
                              : Colors.grey.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isSelected ? theme.colorScheme.primary : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: iconColor.withValues(alpha: 0.15),
                              radius: 20,
                              child: Icon(icon, color: iconColor, size: 22),
                            ),
                            title: Text(
                              label,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 17,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? theme.colorScheme.primary : Colors.black87,
                              ),
                            ),
                            subtitle: key == 'all'
                                ? Text(AppLocalizations.of(context).categoryShowAllSubtitle)
                                : null,
                            trailing: isSelected
                                ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary, size: 24)
                                : null,
                            onTap: () async {
                              await FeedbackService.selection();
                              onSelected(key);
                              if (context.mounted) Navigator.pop(context);
                            },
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

  const CategorySelectorCard({
    super.key,
    required this.categoryKey,
    required this.onTap,
    this.label,
    this.helperText,
  });

  @override
  Widget build(BuildContext context) {
    final category = AppCategories.get(categoryKey);
    final iconColor = category.color;
    final icon = category.icon;
    final catLabel = category.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!.toUpperCase(),
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: iconColor.withValues(alpha: 0.15),
                    radius: 22,
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          catLabel,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          helperText ?? 'Toque para alterar a categoria',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tune_rounded, size: 16, color: AppTheme.carbonBlack),
                        SizedBox(width: 4),
                        Text(
                          'Alterar',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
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
          ),
        ),
      ],
    );
  }
}
