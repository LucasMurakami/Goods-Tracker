import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/status_badge.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/categories/presentation/category_selection_sheet.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/pantry/presentation/widgets/pantry_home_widgets.dart';

class PantryScreen extends ConsumerStatefulWidget {
  const PantryScreen({super.key});

  @override
  ConsumerState<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends ConsumerState<PantryScreen> {
  late TextEditingController _searchController;
  final Set<int> _expandedProductIds = {};
  bool _isSelectionMode = false;
  final Set<int> _selectedItemIds = {};

  List<Map<String, String>> get _categories => AppCategories.filterItems;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(pantrySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatQuantity(PantryItemWithProduct item, AppLocalizations l10n) {
    final qty = item.item.quantity;
    final unit = qty > 1 ? l10n.unitPlural : l10n.unitSingle;
    final label = item.product.quantityLabel;
    if (label != null && label.trim().isNotEmpty) {
      return '$qty $unit • ${label.trim()}';
    }
    return '$qty $unit';
  }

  String _formatGroupQuantity(GroupedPantryItem group, AppLocalizations l10n) {
    final qty = group.totalQuantity;
    final unit = qty > 1 ? l10n.unitPlural : l10n.unitSingle;
    final label = group.product.quantityLabel;
    if (label != null && label.trim().isNotEmpty) {
      return 'Total: $qty $unit • ${label.trim()}';
    }
    return 'Total: $qty $unit';
  }

  String _getLocationLabel(String location, AppLocalizations l10n) {
    switch (location) {
      case 'fridge':
        return l10n.locationFridge;
      case 'freezer':
        return l10n.locationFreezer;
      case 'lavabo':
        return l10n.locationLavabo;
      case 'pantry':
      default:
        return l10n.locationPantry;
    }
  }

  IconData _getLocationIcon(String location) {
    switch (location) {
      case 'fridge':
        return Icons.kitchen;
      case 'freezer':
        return Icons.ac_unit;
      case 'lavabo':
        return Icons.clean_hands_outlined;
      case 'pantry':
      default:
        return Icons.shelves;
    }
  }

  bool _needsAttentionNow(GroupedPantryItem group, DateTime now) {
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: group.nearestExpiry,
      categoryKey: group.product.categoryKey,
    );
    return urgency == ExpiryUrgency.expired || urgency == ExpiryUrgency.urgent;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clock = ref.watch(clockProvider);
    final now = clock.now();
    final itemsAsync = ref.watch(activePantryItemsProvider);
    final allItems = ref.watch(allActivePantryItemsStreamProvider).asData?.value ?? const [];
    final groupedAsync = ref.watch(groupedActivePantryItemsProvider);
    final selectedLocFilter = ref.watch(pantryLocationFilterProvider);
    final selectedCatFilter = ref.watch(pantryCategoryFilterProvider);
    final searchQuery = ref.watch(pantrySearchQueryProvider);
    final viewMode = ref.watch(pantryViewModeProvider);
    final locationCounts = ref.watch(pantryLocationCountsProvider);

    return PopScope(
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelectionMode) {
          _exitSelectionMode();
        }
      },
      child: Scaffold(
        appBar: _isSelectionMode
            ? AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: l10n.btnCancel,
                  onPressed: _exitSelectionMode,
                ),
                title: Text(
                  l10n.homeSelectedCount(_selectedItemIds.length),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.carbonBlack,
                  ),
                ),
                actions: [
                  itemsAsync.maybeWhen(
                    data: (items) {
                      final allIds = items.map((it) => it.item.id).toSet();
                      final allSelected = allIds.isNotEmpty && allIds.every(_selectedItemIds.contains);
                      return TextButton(
                        onPressed: () => _toggleSelectAll(items),
                        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                        child: Text(
                          allSelected ? l10n.bulkDeselectAll : l10n.bulkSelectAll,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppTheme.brandRed,
                          ),
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 8),
                ],
              )
            : null,
        bottomNavigationBar: _isSelectionMode ? _buildSelectionBar(l10n) : null,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Builder(
                builder: (context) {
                  final items = itemsAsync.asData?.value;
                  final groups = groupedAsync.asData?.value ?? const <GroupedPantryItem>[];
                  final isFiltered =
                      searchQuery.isNotEmpty || selectedLocFilter != 'all' || selectedCatFilter != 'all';

                  final useFirst = groups.where((g) => _needsAttentionNow(g, now)).toList();
                  final rest = groups.where((g) => !_needsAttentionNow(g, now)).toList();

                  return CustomScrollView(
                    slivers: [
                      if (!_isSelectionMode) ...[
                        SliverToBoxAdapter(child: _buildHeader(context, allItems, now, l10n)),
                        SliverToBoxAdapter(child: _buildSearchField(searchQuery, l10n)),
                        SliverToBoxAdapter(
                          child: _buildLocationRow(selectedLocFilter, locationCounts, l10n),
                        ),
                        SliverToBoxAdapter(
                          child: _buildChipRow(
                            context: context,
                            selectedCatFilter: selectedCatFilter,
                            selectedLocFilter: selectedLocFilter,
                            hasItems: items != null && items.isNotEmpty,
                            l10n: l10n,
                          ),
                        ),
                      ],
                      if (itemsAsync.hasError && items == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: Text('Erro ao carregar dispensa: ${itemsAsync.error}')),
                        )
                      else if (items == null)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildEmptyState(context, l10n, isFiltered),
                        )
                      else ...[
                        if (useFirst.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: PantrySectionHeader(
                              title: l10n.homeUseFirstTitle,
                              subtitle: l10n.homeUseFirstSubtitle,
                              icon: Icons.local_fire_department_rounded,
                              accent: AppTheme.brandRed,
                              count: useFirst.length,
                            ),
                          ),
                          _buildGroupsSliver(useFirst, viewMode, now, l10n),
                        ],
                        if (rest.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: PantrySectionHeader(
                              title: useFirst.isEmpty ? l10n.homeAllTitle : l10n.homeRestTitle,
                              count: rest.length,
                            ),
                          ),
                          _buildGroupsSliver(rest, viewMode, now, l10n),
                        ],
                        const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsSliver(
    List<GroupedPantryItem> groups,
    String viewMode,
    DateTime now,
    AppLocalizations l10n,
  ) {
    return viewMode == 'grid'
        ? _buildProductSliverGrid(groups, now, l10n)
        : _buildProductSliverList(groups, now, l10n);
  }

  Widget _buildSelectionBar(AppLocalizations l10n) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppTheme.borderHairline, width: 1.0)),
          boxShadow: [
            BoxShadow(color: Color(0x0F000000), offset: Offset(0, -2), blurRadius: 8),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.homeSelectedCount(_selectedItemIds.length),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.carbonBlack,
                    ),
                  ),
                  Text(
                    _selectedItemIds.isEmpty
                        ? 'Toque nos itens para selecionar'
                        : 'Remover da despensa ativa',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.swissRed,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.delete_sweep_outlined, size: 22),
              label: Text(
                'Remover (${_selectedItemIds.length})',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              onPressed: _selectedItemIds.isEmpty
                  ? null
                  : () => _confirmBulkRemove(context, ref.read(pantryRepositoryProvider), l10n),
            ),
          ],
        ),
      ),
    );
  }

  /// Title + a persistent, tappable status strip (replaces the old banner that
  /// disappeared after 4 seconds — seniors need time to read it).
  Widget _buildHeader(
    BuildContext context,
    List<PantryItemWithProduct> allItems,
    DateTime now,
    AppLocalizations l10n,
  ) {
    int expiredCount = 0;
    int urgentCount = 0;
    for (final it in allItems) {
      final urgency = ExpiryStatus.calculateUrgency(
        today: now,
        expirationDate: it.item.expirationDate,
        categoryKey: it.product.categoryKey,
      );
      if (urgency == ExpiryUrgency.expired) {
        expiredCount++;
      } else if (urgency == ExpiryUrgency.urgent) {
        urgentCount++;
      }
    }
    final hasProblems = expiredCount > 0 || urgentCount > 0;
    final stripColor = expiredCount > 0 ? AppTheme.statusExpired : AppTheme.statusUrgent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.navPantry,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined, size: 28),
                tooltip: l10n.settingsTitle,
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          if (allItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Material(
                color: hasProblems ? stripColor.withValues(alpha: 0.08) : AppTheme.statusOkBg,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: hasProblems ? () => context.go('/alerts') : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            hasProblems ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                            color: hasProblems ? stripColor : AppTheme.statusOk,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              hasProblems
                                  ? [
                                      if (expiredCount > 0) l10n.summaryExpired(expiredCount),
                                      if (urgentCount > 0) l10n.summaryExpiringSoon(urgentCount),
                                    ].join(' • ')
                                  : '${l10n.homeAllGood} • ${l10n.summaryTotal(allItems.length)}',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: hasProblems ? stripColor : AppTheme.statusOk,
                              ),
                            ),
                          ),
                          if (hasProblems) ...[
                            Text(
                              l10n.homeSeeAlerts,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppTheme.textPrimary),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchField(String searchQuery, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        onChanged: (text) => ref.read(pantrySearchQueryProvider.notifier).setQuery(text),
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 14, right: 8),
            child: Icon(Icons.search_rounded, size: 26, color: AppTheme.brandRed),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  tooltip: l10n.homeClearFilters,
                  onPressed: () {
                    _searchController.clear();
                    ref.read(pantrySearchQueryProvider.notifier).clear();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationRow(
    String selectedLocFilter,
    LocationItemCounts counts,
    AppLocalizations l10n,
  ) {
    final locations = <(String, String, IconData, int)>[
      ('all', l10n.filterAll, Icons.grid_view_rounded, counts.total),
      ('pantry', l10n.locationPantry, Icons.shelves, counts.pantry),
      ('fridge', l10n.locationFridge, Icons.kitchen, counts.fridge),
      ('freezer', l10n.locationFreezer, Icons.ac_unit, counts.freezer),
      ('lavabo', l10n.locationLavabo, Icons.clean_hands_outlined, counts.lavabo),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
      child: Row(
        children: [
          for (final (key, label, icon, count) in locations)
            Expanded(
              child: LocationTile(
                label: label,
                icon: icon,
                count: count,
                isSelected: selectedLocFilter == key,
                onTap: () {
                  FeedbackService.selection();
                  ref.read(pantryLocationFilterProvider.notifier).setFilter(key);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChipRow({
    required BuildContext context,
    required String selectedCatFilter,
    required String selectedLocFilter,
    required bool hasItems,
    required AppLocalizations l10n,
  }) {
    final isCatFiltered = selectedCatFilter != 'all';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PillChip(
            label: isCatFiltered ? _getCategoryLabel(selectedCatFilter) : l10n.chipCategory,
            icon: isCatFiltered ? ProductThumb.getCategoryIcon(selectedCatFilter) : Icons.tune_rounded,
            isActive: isCatFiltered,
            showDropdown: true,
            onTap: () => _showCategorySheet(context, ref, selectedCatFilter, selectedLocFilter),
            onClear: isCatFiltered
                ? () {
                    FeedbackService.selection();
                    ref.read(pantryCategoryFilterProvider.notifier).setCategory('all');
                  }
                : null,
            clearTooltip: l10n.chipClearCategory,
          ),
          if (hasItems)
            PillChip(
              label: l10n.chipSelect,
              icon: Icons.check_circle_outline_rounded,
              onTap: () => _enterSelectionMode(),
            ),
        ],
      ),
    );
  }

  Widget _buildCountdownBlock({
    required DateTime? expiry,
    required DateTime now,
    required AppLocalizations l10n,
  }) {
    String topText;
    String bottomText;
    Color accentColor;

    if (expiry == null) {
      topText = '—';
      bottomText = 'S/ DATA';
      accentColor = AppTheme.textMuted;
    } else {
      final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
      if (days < 0) {
        topText = '${-days}d';
        bottomText = 'VENCIDO';
        accentColor = AppTheme.swissRed;
      } else if (days == 0) {
        topText = '0';
        bottomText = 'HOJE';
        accentColor = AppTheme.swissRed;
      } else if (days == 1) {
        topText = '1';
        bottomText = 'AMANHÃ';
        accentColor = AppTheme.statusUrgent;
      } else if (days <= 5) {
        topText = days.toString();
        bottomText = 'DIAS';
        accentColor = AppTheme.statusAttention;
      } else {
        topText = days.toString();
        bottomText = 'DIAS';
        accentColor = AppTheme.carbonBlack;
      }
    }

    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                topText,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                  height: 1.1,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                bottomText,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getCategoryLabel(String key) {
    final match = _categories.firstWhere(
      (c) => c['key'] == key,
      orElse: () => {'key': key, 'label': key},
    );
    return match['label']!;
  }

  void _showCategorySheet(
    BuildContext context,
    WidgetRef ref,
    String selectedCatFilter,
    String selectedLocFilter,
  ) {
    final l10n = AppLocalizations.of(context);

    String locationLabel;
    switch (selectedLocFilter) {
      case 'pantry':
        locationLabel = l10n.locationPantry;
        break;
      case 'fridge':
        locationLabel = l10n.locationFridge;
        break;
      case 'freezer':
        locationLabel = l10n.locationFreezer;
        break;
      case 'lavabo':
        locationLabel = l10n.locationLavabo;
        break;
      default:
        locationLabel = 'Todos os locais';
    }

    CategorySelectionSheet.show(
      context: context,
      selectedCategoryKey: selectedCatFilter,
      includeAllOption: true,
      title: l10n.filterByCategory,
      subtitle: 'Filtrando dentro de: $locationLabel',
      onSelected: (key) {
        ref.read(pantryCategoryFilterProvider.notifier).setCategory(key);
      },
      onClear: () {
        ref.read(pantryCategoryFilterProvider.notifier).setCategory('all');
      },
    );
  }

  void _enterSelectionMode([int? initialItemId]) {
    FeedbackService.selection();
    ref.read(pantrySelectionModeProvider.notifier).setSelectionMode(true);
    setState(() {
      _isSelectionMode = true;
      if (initialItemId != null) {
        _selectedItemIds.add(initialItemId);
      }
    });
  }

  void _exitSelectionMode() {
    FeedbackService.selection();
    ref.read(pantrySelectionModeProvider.notifier).setSelectionMode(false);
    setState(() {
      _isSelectionMode = false;
      _selectedItemIds.clear();
    });
  }

  void _toggleItemSelection(int itemId) {
    FeedbackService.selection();
    setState(() {
      if (_selectedItemIds.contains(itemId)) {
        _selectedItemIds.remove(itemId);
      } else {
        _selectedItemIds.add(itemId);
      }
    });
  }

  void _toggleGroupSelection(GroupedPantryItem group) {
    FeedbackService.selection();
    final batchIds = group.batches.map((b) => b.item.id).toSet();
    final allSelected = batchIds.isNotEmpty && batchIds.every(_selectedItemIds.contains);
    setState(() {
      if (allSelected) {
        _selectedItemIds.removeAll(batchIds);
      } else {
        _selectedItemIds.addAll(batchIds);
      }
    });
  }

  void _toggleSelectAll(List<PantryItemWithProduct> allVisibleItems) {
    FeedbackService.selection();
    final allIds = allVisibleItems.map((it) => it.item.id).toSet();
    final allSelected = allIds.isNotEmpty && allIds.every(_selectedItemIds.contains);
    setState(() {
      if (allSelected) {
        _selectedItemIds.clear();
      } else {
        _selectedItemIds.addAll(allIds);
      }
    });
  }

  Widget _buildSelectionIndicator(bool isSelected, {bool isPartial = false}) {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: isSelected || isPartial ? AppTheme.swissRed : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected || isPartial ? AppTheme.swissRed : AppTheme.textMuted,
          width: 2.0,
        ),
      ),
      child: isSelected
          ? const Icon(Icons.check, size: 20, color: Colors.white)
          : isPartial
              ? const Icon(Icons.remove, size: 20, color: Colors.white)
              : null,
    );
  }

  Future<void> _confirmBulkRemove(
    BuildContext context,
    PantryRepository repo,
    AppLocalizations l10n,
  ) async {
    final count = _selectedItemIds.length;
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            const Icon(Icons.delete_sweep_outlined, color: AppTheme.swissRed, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.bulkConfirmRemoveTitle(count),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppTheme.carbonBlack,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          l10n.bulkConfirmRemoveMessage,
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
              count == 1 ? 'Sim, remover' : 'Sim, remover tudo',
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
      final idsToRemove = _selectedItemIds.toList();
      await FeedbackService.warning();
      await repo.bulkSoftDelete(idsToRemove);
      _exitSelectionMode();

      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.bulkRemoveSuccess(count),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontWeight: FontWeight.w600,
              ),
            ),
            action: SnackBarAction(
              label: l10n.actionUndo,
              textColor: AppTheme.statusOk,
              onPressed: () async {
                await repo.bulkUndoStatus(idsToRemove);
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _confirmRemoveBatch(
    BuildContext context,
    PantryItemWithProduct batch,
    int index,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline, color: AppTheme.swissRed, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Remover Lote $index?',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppTheme.carbonBlack,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Deseja remover o Lote $index (${batch.item.quantity} ${batch.item.quantity > 1 ? l10n.unitPlural : l10n.unitSingle}) de "${batch.product.name}" da dispensa ativa?',
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14,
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
      final repo = ref.read(pantryRepositoryProvider);
      await repo.softDeleteItem(batch.item.id);

      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lote $index de "${batch.product.name}" removido da dispensa',
              style: const TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w600),
            ),
            action: SnackBarAction(
              label: l10n.actionUndo,
              textColor: AppTheme.statusOk,
              onPressed: () async {
                await repo.undoStatus(batch.item.id);
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _showBatchRemovalSheet(
    BuildContext context,
    GroupedPantryItem group,
    AppLocalizations l10n,
  ) async {
    final selectedIds = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetContext) {
        return _BatchRemovalBottomSheet(
          group: group,
          l10n: l10n,
          onConfirmRemove: (ids) => Navigator.pop(bottomSheetContext, ids),
        );
      },
    );

    if (selectedIds != null && selectedIds.isNotEmpty && context.mounted) {
      await _executeBulkBatchRemove(context, group, selectedIds, l10n);
    }
  }

  Future<void> _executeBulkBatchRemove(
    BuildContext context,
    GroupedPantryItem group,
    List<int> selectedIds,
    AppLocalizations l10n,
  ) async {
    if (selectedIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline, color: AppTheme.swissRed, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selectedIds.length == 1
                    ? 'Remover 1 lote?'
                    : 'Remover ${selectedIds.length} lotes?',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppTheme.carbonBlack,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Deseja remover ${selectedIds.length} lote(s) de "${group.product.name}" da dispensa ativa?',
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14,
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
      final repo = ref.read(pantryRepositoryProvider);
      await repo.bulkSoftDelete(selectedIds);

      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${selectedIds.length} lote(s) de "${group.product.name}" removido(s) da dispensa',
              style: const TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w600),
            ),
            action: SnackBarAction(
              label: l10n.actionUndo,
              textColor: AppTheme.statusOk,
              onPressed: () async {
                await repo.bulkUndoStatus(selectedIds);
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Widget _buildProductSliverList(
    List<GroupedPantryItem> groups,
    DateTime now,
    AppLocalizations l10n,
  ) {
    return SliverPadding(
      padding: EdgeInsets.zero,
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final group = groups[index];
            final card = group.isGroup
                ? _buildGroupedItemCard(group, now, l10n)
                : _buildItemCard(group.primaryBatch, now, l10n);
            if (index == groups.length - 1) return card;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                card,
                const Divider(indent: 110, endIndent: 16),
              ],
            );
          },
          childCount: groups.length,
        ),
      ),
    );
  }

  Widget _buildProductSliverGrid(
    List<GroupedPantryItem> groups,
    DateTime now,
    AppLocalizations l10n,
  ) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildGridCard(groups[index], now, l10n),
          childCount: groups.length,
        ),
      ),
    );
  }

  Widget _buildGroupedItemCard(GroupedPantryItem group, DateTime now, AppLocalizations l10n) {
    final isExpanded = _expandedProductIds.contains(group.product.id);
    final nearestExpiry = group.nearestExpiry;

    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: nearestExpiry,
      categoryKey: group.product.categoryKey,
    );

    String statusLabel;
    if (nearestExpiry == null) {
      statusLabel = l10n.statusNoDate;
    } else {
      final days = ExpiryStatus.daysRemaining(today: now, expirationDate: nearestExpiry);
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

    final batchIds = group.batches.map((b) => b.item.id).toSet();
    final isGroupFullySelected = batchIds.isNotEmpty && batchIds.every(_selectedItemIds.contains);
    final isGroupPartiallySelected = !isGroupFullySelected && batchIds.any(_selectedItemIds.contains);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: ((isGroupFullySelected || isGroupPartiallySelected))
              ? const BorderSide(color: AppTheme.swissRed, width: 2)
              : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              if (_isSelectionMode) {
                _toggleGroupSelection(group);
              } else {
                setState(() {
                  if (isExpanded) {
                    _expandedProductIds.remove(group.product.id);
                  } else {
                    _expandedProductIds.add(group.product.id);
                  }
                });
              }
            },
            onLongPress: () {
              if (!_isSelectionMode) {
                _enterSelectionMode(group.batches.first.item.id);
              } else {
                _toggleGroupSelection(group);
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isSelectionMode)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _buildSelectionIndicator(
                        isGroupFullySelected,
                        isPartial: isGroupPartiallySelected,
                      ),
                    ),
                  ProductThumb(
                    imageUrl: group.product.imageUrl,
                    photoPath: group.product.photoPath,
                    categoryKey: group.product.categoryKey,
                    size: 78,
                    borderRadius: 16,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.product.name,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${group.batchCount} lotes',
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.carbonBlack,
                              ),
                            ),
                            const Text(
                              '•',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                            Text(
                              _formatGroupQuantity(group, l10n),
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusBadge(urgency: urgency, label: statusLabel),
                            if (nearestExpiry != null)
                              Text(
                                DateFormat('dd/MM/yyyy').format(nearestExpiry),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    children: [
                      _buildCountdownBlock(expiry: nearestExpiry, now: now, l10n: l10n),
                      const SizedBox(height: 4),
                      Icon(
                        isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Container(
              color: AppTheme.surfaceSunken,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 15, color: AppTheme.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        'Lotes com validades diferentes (${group.batchCount}):',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (int i = 0; i < group.batches.length; i++)
                    _buildBatchTile(group.batches[i], i + 1, now, l10n),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ref.read(addProductControllerProvider.notifier).loadFromProduct(group.product);
                            context.push('/add/expiry');
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.add_circle_outline, size: 16, color: AppTheme.carbonBlack),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Adicionar lote',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.carbonBlack,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showBatchRemovalSheet(context, group, l10n),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.swissRed),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.batchRemoveSideBySide,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.swissRed,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBatchTile(
    PantryItemWithProduct batch,
    int index,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final expiry = batch.item.expirationDate;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: batch.product.categoryKey,
    );

    String batchDateLabel;
    if (expiry == null) {
      batchDateLabel = l10n.statusNoDate;
    } else {
      final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
      final formatted = DateFormat('dd/MM/yyyy').format(expiry);
      if (days < 0) {
        batchDateLabel = '$formatted (${l10n.statusExpiredDaysAgo(-days)})';
      } else if (days == 0) {
        batchDateLabel = '$formatted (${l10n.statusExpiresToday})';
      } else if (days == 1) {
        batchDateLabel = '$formatted (${l10n.statusExpiresTomorrow})';
      } else {
        batchDateLabel = '$formatted (${l10n.statusExpiresInDays(days)})';
      }
    }

    final fullness = batch.item.fullnessPercent;

    final isBatchSelected = _selectedItemIds.contains(batch.item.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBatchSelected ? AppTheme.swissRed : AppTheme.borderHairline,
          width: isBatchSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (_isSelectionMode) {
            _toggleItemSelection(batch.item.id);
          } else {
            context.push('/pantry/item/${batch.item.id}');
          }
        },
        onLongPress: () {
          if (!_isSelectionMode) {
            _enterSelectionMode(batch.item.id);
          } else {
            _toggleItemSelection(batch.item.id);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (_isSelectionMode)
                _buildSelectionIndicator(isBatchSelected),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCardTinted,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Lote $index',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${batch.item.quantity} ${batch.item.quantity > 1 ? l10n.unitPlural : l10n.unitSingle}',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(_getLocationIcon(batch.item.location), size: 14, color: AppTheme.textSecondary),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            _getLocationLabel(batch.item.location, l10n),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              color: AppTheme.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (batch.item.priceCents != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '• ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(batch.item.priceCents! / 100)}',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            batchDateLabel,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: urgency == ExpiryUrgency.expired
                                  ? AppTheme.swissRed
                                  : (urgency == ExpiryUrgency.urgent || urgency == ExpiryUrgency.attention)
                                      ? AppTheme.statusUrgent
                                      : AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (fullness < 100) ...[
                          const SizedBox(width: 6),
                          Text(
                            '• $fullness%',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _confirmRemoveBatch(context, batch, index, l10n),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.delete_outline, size: 24, color: AppTheme.swissRed),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(PantryItemWithProduct item, DateTime now, AppLocalizations l10n) {
    final expiry = item.item.expirationDate;

    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: item.product.categoryKey,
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

    final itemId = item.item.id;
    final isSelected = _selectedItemIds.contains(itemId);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppTheme.swissRed : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (_isSelectionMode) {
            _toggleItemSelection(itemId);
          } else {
            context.push('/pantry/item/$itemId');
          }
        },
        onLongPress: () {
          if (!_isSelectionMode) {
            _enterSelectionMode(itemId);
          } else {
            _toggleItemSelection(itemId);
          }
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isSelectionMode)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _buildSelectionIndicator(isSelected),
                ),
              ProductThumb(
                imageUrl: item.product.imageUrl,
                photoPath: item.product.photoPath,
                categoryKey: item.product.categoryKey,
                size: 78,
                borderRadius: 16,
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
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          '1 lote',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                        const Text(
                          '•',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                        Text(
                          'Total: ${_formatQuantity(item, l10n)}',
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(urgency: urgency, label: statusLabel),
                        if (expiry != null)
                          Text(
                            DateFormat('dd/MM/yyyy').format(expiry),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  _buildCountdownBlock(expiry: expiry, now: now, l10n: l10n),
                  const SizedBox(height: 4),
                  const Icon(Icons.chevron_right, size: 20, color: AppTheme.textMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridCard(GroupedPantryItem group, DateTime now, AppLocalizations l10n) {
    final nearestExpiry = group.nearestExpiry;

    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: nearestExpiry,
      categoryKey: group.product.categoryKey,
    );

    String statusLabel;
    if (nearestExpiry == null) {
      statusLabel = l10n.statusNoDate;
    } else {
      final days = ExpiryStatus.daysRemaining(today: now, expirationDate: nearestExpiry);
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

    final batchIds = group.batches.map((b) => b.item.id).toSet();
    final isGroupFullySelected = batchIds.isNotEmpty && batchIds.every(_selectedItemIds.contains);
    final isGroupPartiallySelected = !isGroupFullySelected && batchIds.any(_selectedItemIds.contains);
    final isSelected = isGroupFullySelected || isGroupPartiallySelected;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected ? AppTheme.swissRed : AppTheme.borderHairline,
          width: isSelected ? 2.0 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.swissRed.withValues(alpha: 0.04),
                    AppTheme.swissRed.withValues(alpha: 0.01),
                  ],
                )
              : null,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (_isSelectionMode) {
              _toggleGroupSelection(group);
            } else {
              if (group.isGroup) {
                _showGroupBatchesSheet(context, group, now, l10n);
              } else {
                context.push('/pantry/item/${group.primaryBatch.item.id}');
              }
            }
          },
          onLongPress: () {
            if (!_isSelectionMode) {
              _enterSelectionMode(group.batches.first.item.id);
            } else {
              _toggleGroupSelection(group);
            }
          },
          child: Stack(
            children: [
              // Main content column
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Photo area - fills top portion with subtle category tint
                  Expanded(
                    flex: 5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Product photo
                        ProductThumb(
                          imageUrl: group.product.imageUrl,
                          photoPath: group.product.photoPath,
                          categoryKey: group.product.categoryKey,
                          size: double.infinity,
                          borderRadius: 0,
                        ),
                        // Batch count badge for grouped items
                        if (group.isGroup)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 0.5),
                              ),
                              child: Text(
                                '${group.batchCount} lotes',
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Info area
                  Expanded(
                    flex: 7,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Product name
                          Text(
                            group.product.name,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              height: 1.15,
                              letterSpacing: -0.1,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          // Quantity
                          Text(
                            _formatGroupQuantity(group, l10n),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSecondary,
                              height: 1.15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          // Status badge
                          StatusBadge(urgency: urgency, label: statusLabel),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Selection indicator overlay
              if (_isSelectionMode)
                Positioned(
                  top: 10,
                  left: 10,
                  child: _buildSelectionIndicator(
                    isGroupFullySelected,
                    isPartial: isGroupPartiallySelected,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGroupBatchesSheet(
    BuildContext context,
    GroupedPantryItem group,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    ProductThumb(
                      imageUrl: group.product.imageUrl,
                      photoPath: group.product.photoPath,
                      categoryKey: group.product.categoryKey,
                      size: 56,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.product.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (group.product.brand != null && group.product.brand!.isNotEmpty)
                            Text(
                              group.product.brand!,
                              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                            ),
                          Text(
                            'Total: ${group.totalQuantity} un • ${group.batchCount} lotes',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Text(
                  'Lotes com datas de validade diferentes:',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: group.batches.length,
                    itemBuilder: (context, idx) {
                      final batch = group.batches[idx];
                      return _buildBatchTile(batch, idx + 1, now, l10n);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                BigButton(
                  label: 'Adicionar novo lote deste produto',
                  icon: Icons.add_to_photos_rounded,
                  isPrimary: false,
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref.read(addProductControllerProvider.notifier).loadFromProduct(group.product);
                    context.push('/add/expiry');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n, bool isFiltered) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered ? Icons.search_off : Icons.inventory_2_outlined,
              size: 72,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              isFiltered ? l10n.homeNoResultsTitle : l10n.pantryEmptyTitle,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? l10n.homeNoResultsSubtitle
                  : l10n.pantryEmptySubtitle,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (isFiltered)
              FilledButton.tonalIcon(
                onPressed: () {
                  _searchController.clear();
                  ref.read(pantrySearchQueryProvider.notifier).clear();
                  ref.read(pantryLocationFilterProvider.notifier).setFilter('all');
                  ref.read(pantryCategoryFilterProvider.notifier).setCategory('all');
                },
                icon: const Icon(Icons.refresh),
                label: Text(l10n.homeClearFilters, style: const TextStyle(fontSize: 17)),
              )
            else
              BigButton(
                label: l10n.addFirstProduct,
                icon: Icons.add_circle_outline,
                onPressed: () => context.go('/add'),
              ),
          ],
        ),
      ),
    );
  }
}

class _BatchRemovalBottomSheet extends StatefulWidget {
  final GroupedPantryItem group;
  final AppLocalizations l10n;
  final void Function(List<int> selectedIds) onConfirmRemove;

  const _BatchRemovalBottomSheet({
    required this.group,
    required this.l10n,
    required this.onConfirmRemove,
  });

  @override
  State<_BatchRemovalBottomSheet> createState() => _BatchRemovalBottomSheetState();
}

class _BatchRemovalBottomSheetState extends State<_BatchRemovalBottomSheet> {
  late Set<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = {};
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedIds.length == widget.group.batches.length) {
        _selectedIds.clear();
      } else {
        _selectedIds = widget.group.batches.map((b) => b.item.id).toSet();
      }
    });
  }

  void _toggleItem(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final allSelected = widget.group.batches.isNotEmpty &&
        _selectedIds.length == widget.group.batches.length;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.borderHairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.delete_outline, color: AppTheme.swissRed, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.l10n.batchRemovalSheetTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                      Text(
                        widget.group.product.name,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _toggleSelectAll,
                  child: Text(
                    allSelected ? widget.l10n.bulkDeselectAll : widget.l10n.bulkSelectAll,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.carbonBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.l10n.batchRemovalSheetSubtitle,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.group.batches.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final batch = widget.group.batches[index];
                  final isSelected = _selectedIds.contains(batch.item.id);
                  final expiry = batch.item.expirationDate;
                  String dateLabel = widget.l10n.statusNoDate;
                  if (expiry != null) {
                    final days = ExpiryStatus.daysRemaining(today: now, expirationDate: expiry);
                    final formatted = DateFormat('dd/MM/yyyy').format(expiry);
                    if (days < 0) {
                      dateLabel = '$formatted (${widget.l10n.statusExpiredDaysAgo(-days)})';
                    } else if (days == 0) {
                      dateLabel = '$formatted (${widget.l10n.statusExpiresToday})';
                    } else {
                      dateLabel = '$formatted (${widget.l10n.statusExpiresInDays(days)})';
                    }
                  }

                  return InkWell(
                    onTap: () => _toggleItem(batch.item.id),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFFFF1F2) : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? AppTheme.swissRed : AppTheme.borderHairline,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: isSelected ? AppTheme.swissRed : AppTheme.textMuted,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Lote ${index + 1}',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.carbonBlack,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${batch.item.quantity} ${batch.item.quantity > 1 ? widget.l10n.unitPlural : widget.l10n.unitSingle}',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dateLabel,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 12,
                                    color: expiry != null &&
                                            ExpiryStatus.daysRemaining(
                                                    today: now, expirationDate: expiry) <
                                                0
                                        ? AppTheme.swissRed
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppTheme.borderHairline),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      widget.l10n.btnCancel,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.carbonBlack,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => widget.onConfirmRemove(_selectedIds.toList()),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.swissRed,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      _selectedIds.isEmpty
                          ? widget.l10n.batchRemoveAction
                          : '${widget.l10n.batchRemoveAction} (${_selectedIds.length})',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

