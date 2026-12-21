import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/feedback/feedback_service.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/core/widgets/big_button.dart';
import 'package:dispensa_livre/core/widgets/confirm_dialog.dart';
import 'package:dispensa_livre/core/widgets/expiry_display.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/core/widgets/product_thumb.dart';
import 'package:dispensa_livre/core/widgets/status_badge.dart';
import 'package:dispensa_livre/core/widgets/undo_snackbar.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/categories/presentation/category_selection_sheet.dart';
import 'package:dispensa_livre/features/family/data/family_sync_service.dart';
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
  static const int _pageSize = 20;
  int _currentPage = 1;
  String _paginationScopeKey = '';
  final ScrollController _scrollController = ScrollController();
  late TextEditingController _searchController;
  final Set<int> _expandedProductIds = {};
  bool _isSelectionMode = false;
  final Set<int> _selectedItemIds = {};

  List<Map<String, String>> get _categories => AppCategories.filterItems;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: ref.read(pantrySearchQueryProvider));
    _isSelectionMode = ref.read(pantrySelectionModeProvider);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// "8 unidades • 1 L" — how many, and the package size when known.
  String _formatGroupQuantity(GroupedPantryItem group, AppLocalizations l10n) {
    final label = group.product.quantityLabel;
    return [
      l10n.unitCount(group.totalQuantity),
      if (label != null && label.trim().isNotEmpty) label.trim(),
    ].join(' • ');
  }

  /// Where the product is kept. Batches in several places show each one.
  String _formatGroupLocations(GroupedPantryItem group, AppLocalizations l10n) {
    final keys = group.batches.map((b) => b.item.location).toSet().toList();
    return keys.map((k) => _getLocationLabel(k, l10n)).join(', ');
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
    final allItems = ref.watch(alertEligiblePantryItemsProvider).asData?.value ?? const [];
    final groupedAsync = ref.watch(groupedActivePantryItemsProvider);
    final selectedLocFilter = ref.watch(pantryLocationFilterProvider);
    final selectedCatFilter = ref.watch(pantryCategoryFilterProvider);
    final searchQuery = ref.watch(pantrySearchQueryProvider);
    final sort = ref.watch(pantrySortProvider);
    final viewMode = ref.watch(pantryViewModeProvider);
    final locationCounts = ref.watch(pantryLocationCountsProvider);
    final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
    final activePantry = ref.watch(activePantryProvider);
    final providerSelectionMode = ref.watch(pantrySelectionModeProvider);
    if (providerSelectionMode && !_isSelectionMode) {
      _isSelectionMode = true;
    }

    return PopScope(
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelectionMode) {
          _exitSelectionMode();
        }
      },
      child: Scaffold(
        bottomNavigationBar: _isSelectionMode ? _buildSelectionBar(l10n, families, activePantry) : null,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Builder(
                builder: (context) {
                  final items = itemsAsync.asData?.value;
                  final groups = groupedAsync.asData?.value ?? const <GroupedPantryItem>[];
                  final isFiltered = searchQuery.isNotEmpty || selectedLocFilter != 'all' || selectedCatFilter != 'all';

                  // A–Z and Últimos adicionados are flat lists; by expiry, what needs using
                  // now gets its own shelf on top.
                  final byName = sort == 'name';
                  final byRecent = sort == 'recent';
                  final flatList = byName || byRecent;
                  final useFirst = flatList
                      ? const <GroupedPantryItem>[]
                      : groups.where((g) => _needsAttentionNow(g, now)).toList();
                  final rest = flatList ? groups : groups.where((g) => !_needsAttentionNow(g, now)).toList();

                  final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
                  final activePantry = ref.watch(activePantryProvider);
                  final scopeKey =
                      '$activePantry|$selectedLocFilter|$selectedCatFilter|$searchQuery|$sort';
                  if (scopeKey != _paginationScopeKey) {
                    _paginationScopeKey = scopeKey;
                    _currentPage = 1;
                  }
                  final totalPages = rest.isEmpty ? 1 : ((rest.length - 1) ~/ _pageSize) + 1;
                  final currentPage = _currentPage.clamp(1, totalPages);
                  _currentPage = currentPage;
                  final visibleRest = rest
                      .skip((currentPage - 1) * _pageSize)
                      .take(_pageSize)
                      .toList();

                  final scrollView = CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      SliverToBoxAdapter(
                        child: _buildHeader(
                          context,
                          allItems,
                          items ?? const [],
                          families,
                          activePantry,
                          now,
                          l10n,
                        ),
                      ),
                      SliverToBoxAdapter(child: _buildSearchField(searchQuery, l10n)),
                      SliverToBoxAdapter(child: _buildLocationRow(selectedLocFilter, locationCounts, l10n)),
                      SliverToBoxAdapter(
                        child: _buildChipRow(
                          context: context,
                          selectedCatFilter: selectedCatFilter,
                          selectedLocFilter: selectedLocFilter,
                          hasItems: items != null && items.isNotEmpty,
                          l10n: l10n,
                        ),
                      ),
                      if (_isSelectionMode)
                        SliverToBoxAdapter(
                          child: _buildInlineSelectionHeader(items ?? const [], l10n),
                        ),
                      if (itemsAsync.hasError && items == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                l10n.loadError,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 18, color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                        )
                      else if (items == null)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (items.isEmpty)
                        SliverFillRemaining(hasScrollBody: false, child: _buildEmptyState(context, l10n, isFiltered))
                      else ...[
                        if (useFirst.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: ShelfTitle(
                              title: '${l10n.homeUseFirstTitle} (${useFirst.length})',
                              subtitle: l10n.homeUseFirstSubtitle,
                            ),
                          ),
                          _buildGroupsSliver(useFirst, viewMode, now, l10n),
                        ],
                        if (rest.isNotEmpty) ...[
                          if (useFirst.isNotEmpty && (_isSelectionMode || isFiltered))
                            const SliverToBoxAdapter(
                              child: Padding(padding: EdgeInsets.only(top: 16), child: SectionBand()),
                            ),
                          SliverToBoxAdapter(
                            child: ShelfTitle(
                              title:
                                  '${byRecent
                                      ? 'Últimos adicionados'
                                      : byName
                                      ? l10n.homeAzTitle
                                      : useFirst.isEmpty
                                      ? l10n.homeAllTitle
                                      : l10n.homeRestTitle} (${rest.length})',
                            ),
                          ),
                          _buildGroupsSliver(visibleRest, viewMode, now, l10n),
                          if (totalPages > 1)
                            SliverToBoxAdapter(
                              child: _buildPaginationBar(currentPage, totalPages, rest.length),
                            ),
                        ],
                        const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ],
                  );
                  if (activePantry != 'personal') {
                    return RefreshIndicator(
                      onRefresh: () => ref
                          .read(familySyncServiceProvider)
                          .syncNow(force: true),
                      child: scrollView,
                    );
                  }
                  return scrollView;
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsSliver(List<GroupedPantryItem> groups, String viewMode, DateTime now, AppLocalizations l10n) {
    return viewMode == 'grid' ? _buildProductSliverGrid(groups, now, l10n) : _buildProductSliverList(groups, now, l10n);
  }

  Widget _buildInlineSelectionHeader(
    List<PantryItemWithProduct> items,
    AppLocalizations l10n,
  ) {
    final allIds = items.map((it) => it.item.id).toSet();
    final allSelected = allIds.isNotEmpty && allIds.every(_selectedItemIds.contains);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.brandRedSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeSelectedCount(_selectedItemIds.length),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.carbonBlack,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _toggleSelectAll(items),
              style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
              child: Text(
                allSelected ? l10n.bulkDeselectAll : l10n.bulkSelectAll,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: AppTheme.brandRed,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              tooltip: l10n.btnCancel,
              onPressed: _exitSelectionMode,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionBar(
    AppLocalizations l10n,
    List<Pantry> families,
    String activePantry,
  ) {
    final canSendToFamily = activePantry == 'personal' && families.isNotEmpty;
    final canSendToPersonal = activePantry != 'personal';
    final hasTransferAction = canSendToFamily || canSendToPersonal;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.borderHairline, width: 1.0)),
        boxShadow: [BoxShadow(color: Color(0x0F000000), offset: Offset(0, -2), blurRadius: 8)],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: hasTransferAction
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.homeSelectedCount(_selectedItemIds.length),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedItemIds.isEmpty
                              ? l10n.bulkHintTapItems
                              : 'Escolha uma ação abaixo',
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(canSendToFamily ? Icons.family_restroom : Icons.person_outline, size: 20),
                            label: Text(
                              canSendToFamily ? 'Enviar p/ Família' : 'Enviar p/ Pessoal',
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            onPressed: _selectedItemIds.isEmpty
                                ? null
                                : () {
                                    if (canSendToFamily) {
                                      _showTransferToFamilySheet(context, families);
                                    } else {
                                      _showTransferToPersonalSheet(context);
                                    }
                                  },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.swissRed,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                            label: Text(
                              l10n.bulkRemoveButton(_selectedItemIds.length),
                              softWrap: true,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            onPressed: _selectedItemIds.isEmpty
                                ? null
                                : () => _confirmBulkRemove(
                                      context,
                                      ref.read(pantryRepositoryProvider),
                                      l10n,
                                    ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Row(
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
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                        Text(
                          _selectedItemIds.isEmpty ? l10n.bulkHintTapItems : l10n.bulkHintRemove,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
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
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                    label: Text(
                      l10n.bulkRemoveButton(_selectedItemIds.length),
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
      ),
    );
  }

  Future<void> _showTransferToFamilySheet(
    BuildContext context,
    List<Pantry> families,
  ) async {
    String selectedFamilyId = families.first.id;
    bool isTransferring = false;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final targetFamily =
                families.where((f) => f.id == selectedFamilyId).firstOrNull ??
                    families.first;

            Future<void> runTransfer({required bool removeFromPersonal}) async {
              setSheetState(() => isTransferring = true);
              try {
                final count = _selectedItemIds.length;
                await ref.read(pantryRepositoryProvider).transferItemsToFamily(
                      familyId: targetFamily.id,
                      itemIds: _selectedItemIds.toList(),
                      removeFromPersonal: removeFromPersonal,
                    );
                ref.read(familySyncServiceProvider).scheduleDebouncedSync();
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _exitSelectionMode();
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      removeFromPersonal
                          ? '$count item(ns) movido(s) para ${targetFamily.name}.'
                          : '$count item(ns) copiado(s) para ${targetFamily.name}.',
                    ),
                  ),
                );
              } finally {
                if (ctx.mounted) {
                  setSheetState(() => isTransferring = false);
                }
              }
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Enviar ${_selectedItemIds.length} item(ns) para a Família',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (families.length > 1) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in families) ...[
                              ChoiceChip(
                                label: Text(f.name),
                                selected: f.id == targetFamily.id,
                                onSelected: isTransferring
                                    ? null
                                    : (_) {
                                        setSheetState(() {
                                          selectedFamilyId = f.id;
                                        });
                                      },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.icon(
                        onPressed: isTransferring
                            ? null
                            : () => runTransfer(removeFromPersonal: true),
                        icon: const Icon(Icons.drive_file_move_outline),
                        label: const Text(
                          'Tirar da minha e colocar na Família',
                          softWrap: true,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: OutlinedButton.icon(
                        onPressed: isTransferring
                            ? null
                            : () => runTransfer(removeFromPersonal: false),
                        icon: const Icon(Icons.copy_all_outlined),
                        label: const Text(
                          'Criar cópia separada na Família',
                          softWrap: true,
                          textAlign: TextAlign.center,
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

  Future<void> _showTransferToPersonalSheet(BuildContext context) async {
    bool isTransferring = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> runTransfer({required bool removeFromFamily}) async {
              setSheetState(() => isTransferring = true);
              try {
                final count = _selectedItemIds.length;
                await ref.read(pantryRepositoryProvider).transferItemsToPersonal(
                      itemIds: _selectedItemIds.toList(),
                      removeFromFamily: removeFromFamily,
                    );
                if (removeFromFamily) {
                  ref.read(familySyncServiceProvider).scheduleDebouncedSync();
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _exitSelectionMode();
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      removeFromFamily
                          ? '$count item(ns) movido(s) para a sua Despensa.'
                          : '$count item(ns) copiado(s) para a sua Despensa.',
                    ),
                  ),
                );
              } finally {
                if (ctx.mounted) {
                  setSheetState(() => isTransferring = false);
                }
              }
            }

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Enviar ${_selectedItemIds.length} item(ns) para a minha Despensa',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.icon(
                        onPressed: isTransferring
                            ? null
                            : () => runTransfer(removeFromFamily: true),
                        icon: const Icon(Icons.drive_file_move_outline),
                        label: const Text(
                          'Tirar da Família e colocar na minha',
                          softWrap: true,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: OutlinedButton.icon(
                        onPressed: isTransferring
                            ? null
                            : () => runTransfer(removeFromFamily: false),
                        icon: const Icon(Icons.copy_all_outlined),
                        label: const Text(
                          'Criar cópia na minha Despensa',
                          softWrap: true,
                          textAlign: TextAlign.center,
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

  /// Title, how many products are kept, and a persistent, tappable status
  /// strip (seniors need time to read it, so it never disappears on its own).
  String _familyDisplayTitle(Pantry family) {
    return family.name.toLowerCase().startsWith('despensa')
        ? family.name
        : 'Despensa ${family.name}';
  }

  void _showPantryPickerSheet(
    BuildContext context,
    List<Pantry> families,
    String activePantry,
    AppLocalizations l10n,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Trocar despensa',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(l10n.navPantry),
                  trailing: activePantry == 'personal'
                      ? const Icon(Icons.check, color: AppTheme.brandRed)
                      : null,
                  onTap: () {
                    ref.read(activePantryProvider.notifier).setPantry('personal');
                    Navigator.pop(ctx);
                  },
                ),
                for (final f in families)
                  ListTile(
                    leading: const Icon(Icons.family_restroom),
                    title: Text(_familyDisplayTitle(f)),
                    trailing: activePantry == f.id
                        ? const Icon(Icons.check, color: AppTheme.brandRed)
                        : null,
                    onTap: () {
                      ref.read(activePantryProvider.notifier).setPantry(f.id);
                      Navigator.pop(ctx);
                    },
                  ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.group_outlined),
                  title: const Text('Gerenciar famílias e membros'),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push(
                      '/family/settings',
                      extra: activePantry != 'personal' ? activePantry : null,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_circle_outline, color: AppTheme.brandRed),
                  title: const Text(
                    'Nova família ou entrar com código',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.brandRed,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/family/setup');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    List<PantryItemWithProduct> allItems,
    List<PantryItemWithProduct> scopedItems,
    List<Pantry> families,
    String activePantry,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final hasFamilies = families.isNotEmpty;
    final summaryItems = hasFamilies ? scopedItems : allItems;
    Pantry? selectedFamily;
    if (activePantry != 'personal') {
      for (final f in families) {
        if (f.id == activePantry) {
          selectedFamily = f;
          break;
        }
      }
    }
    final isPersonal = selectedFamily == null;
    final activeTitle = isPersonal ? l10n.navPantry : _familyDisplayTitle(selectedFamily);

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
    final stripBg = expiredCount > 0 ? AppTheme.statusExpiredBg : AppTheme.statusUrgentBg;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: !hasFamilies
                    ? Semantics(
                        header: true,
                        child: Text(
                          l10n.navPantry,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      )
                    : Semantics(
                        header: true,
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _showPantryPickerSheet(
                            context,
                            families,
                            activePantry,
                            l10n,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    activeTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 24,
                                  color: AppTheme.brandRed,
                                ),
                              ],
                            ),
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
          if (allItems.isNotEmpty && hasProblems)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 12),
              child: Material(
                color: stripBg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.go('/alerts'),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 60),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: stripColor, shape: BoxShape.circle),
                            child: const Icon(Icons.priority_high_rounded, color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Each count stays whole: lines break between
                                // "1 vencido" and "2 vencem logo", never inside.
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 2,
                                  children: [
                                    for (final (i, part) in [
                                      if (expiredCount > 0) l10n.summaryExpired(expiredCount),
                                      if (urgentCount > 0) l10n.summaryExpiringSoon(urgentCount),
                                    ].indexed)
                                      Text(
                                        i == 0 ? part : '• $part',
                                        style: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          height: 1.3,
                                          color: stripColor,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.homeSeeAlerts,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    decoration: TextDecoration.underline,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppTheme.textPrimary, size: 28),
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
          fontSize: 15,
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
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationRow(String selectedLocFilter, LocationItemCounts counts, AppLocalizations l10n) {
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
      padding: const EdgeInsets.only(top: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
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
            const SizedBox(width: 8),
            PillChip(
              label: switch (ref.watch(pantrySortProvider)) {
                'name' => l10n.sortChipName,
                'recent' => 'Últimos adicionados',
                _ => l10n.sortChipExpiry,
              },
              icon: Icons.swap_vert_rounded,
              showDropdown: true,
              onTap: () => _showSortSheet(context),
            ),
            if (hasItems) ...[
              const SizedBox(width: 8),
              PillChip(
                label: l10n.chipSelect,
                icon: Icons.check_circle_outline_rounded,
                isActive: _isSelectionMode,
                onTap: () => _isSelectionMode ? _exitSelectionMode() : _enterSelectionMode(),
                onClear: _isSelectionMode ? _exitSelectionMode : null,
                clearTooltip: l10n.btnCancel,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getCategoryLabel(String key) {
    final match = _categories.firstWhere((c) => c['key'] == key, orElse: () => {'key': key, 'label': key});
    return match['label']!;
  }

  void _showSortSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = ref.read(pantrySortProvider);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        Widget option(String key, String label, IconData icon) => SelectTile(
          label: label,
          icon: icon,
          selected: current == key,
          expand: true,
          minHeight: 64,
          onTap: () {
            FeedbackService.selection();
            ref.read(pantrySortProvider.notifier).setSort(key);
            Navigator.pop(ctx);
          },
        );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.sortSheetTitle,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                option('expiry', l10n.sortOptionExpiry, Icons.event_rounded),
                const SizedBox(height: 10),
                option('recent', 'Últimos adicionados', Icons.schedule_rounded),
                const SizedBox(height: 10),
                option('name', l10n.sortOptionName, Icons.sort_by_alpha_rounded),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCategorySheet(BuildContext context, WidgetRef ref, String selectedCatFilter, String selectedLocFilter) {
    final l10n = AppLocalizations.of(context);

    final locationLabel = selectedLocFilter == 'all' ? l10n.allLocations : _getLocationLabel(selectedLocFilter, l10n);

    CategorySelectionSheet.show(
      context: context,
      selectedCategoryKey: selectedCatFilter,
      includeAllOption: true,
      title: l10n.filterByCategory,
      subtitle: l10n.filteringWithin(locationLabel),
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
        border: Border.all(color: isSelected || isPartial ? AppTheme.swissRed : AppTheme.textMuted, width: 2.0),
      ),
      child: isSelected
          ? const Icon(Icons.check, size: 20, color: Colors.white)
          : isPartial
          ? const Icon(Icons.remove, size: 20, color: Colors.white)
          : null,
    );
  }

  Future<void> _confirmBulkRemove(BuildContext context, PantryRepository repo, AppLocalizations l10n) async {
    final count = _selectedItemIds.length;
    if (count == 0) return;

    final confirmed = await showConfirmDialog(
      context,
      title: l10n.bulkConfirmRemoveTitle(count),
      message: l10n.bulkConfirmRemoveMessage,
      confirmLabel: count == 1 ? l10n.bulkConfirmYesOne : l10n.bulkConfirmYesMany,
      icon: Icons.delete_sweep_outlined,
    );

    if (confirmed && context.mounted) {
      final idsToRemove = _selectedItemIds.toList();
      await FeedbackService.warning();
      await repo.bulkSoftDelete(idsToRemove);
      _exitSelectionMode();

      if (context.mounted) {
        showUndoSnackBar(
          context,
          message: l10n.bulkRemoveSuccess(count),
          onUndo: () => repo.bulkUndoStatus(idsToRemove),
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
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.batchRemoveOneTitle(index),
      message: l10n.batchRemoveOneMessage(batch.product.name, l10n.unitCount(batch.item.quantity)),
      confirmLabel: l10n.actionRemove,
    );

    if (confirmed && context.mounted) {
      await FeedbackService.warning();
      final repo = ref.read(pantryRepositoryProvider);
      await repo.softDeleteItem(batch.item.id);

      if (context.mounted) {
        showUndoSnackBar(
          context,
          message: l10n.batchRemovedMany(1, batch.product.name),
          onUndo: () => repo.undoStatus(batch.item.id),
        );
      }
    }
  }

  Future<void> _showBatchRemovalSheet(BuildContext context, GroupedPantryItem group, AppLocalizations l10n) async {
    final selectedIds = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (bottomSheetContext) {
        return _BatchRemovalBottomSheet(
          group: group,
          l10n: l10n,
          now: ref.read(clockProvider).now(),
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

    final confirmed = await showConfirmDialog(
      context,
      title: l10n.batchRemoveManyTitle(selectedIds.length),
      message: l10n.batchRemoveManyMessage(selectedIds.length, group.product.name),
      confirmLabel: l10n.actionRemove,
    );

    if (confirmed && context.mounted) {
      await FeedbackService.warning();
      final repo = ref.read(pantryRepositoryProvider);
      await repo.bulkSoftDelete(selectedIds);

      if (context.mounted) {
        showUndoSnackBar(
          context,
          message: l10n.batchRemovedMany(selectedIds.length, group.product.name),
          onUndo: () => repo.bulkUndoStatus(selectedIds),
        );
      }
    }
  }

  Widget _buildProductSliverList(List<GroupedPantryItem> groups, DateTime now, AppLocalizations l10n) {
    return SliverPadding(
      padding: EdgeInsets.zero,
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final group = groups[index];
          final card = _buildProductCard(group, now, l10n);
          if (index == groups.length - 1) return card;
          return Column(mainAxisSize: MainAxisSize.min, children: [card, const Divider(indent: 110, endIndent: 16)]);
        }, childCount: groups.length),
      ),
    );
  }

  void _goToPage(int page) {
    FeedbackService.selection();
    setState(() => _currentPage = page);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  List<int> _visiblePageNumbers(int current, int total) {
    if (total <= 5) {
      return [for (int i = 1; i <= total; i++) i];
    }
    final pages = <int>{1, total};
    for (int p = current - 1; p <= current + 1; p++) {
      if (p >= 1 && p <= total) pages.add(p);
    }
    final sorted = pages.toList()..sort();
    final result = <int>[];
    for (int i = 0; i < sorted.length; i++) {
      if (i > 0 && sorted[i] - sorted[i - 1] > 1) {
        result.add(-1);
      }
      result.add(sorted[i]);
    }
    return result;
  }

  Widget _buildPaginationBar(int currentPage, int totalPages, int totalItems) {
    final pages = _visiblePageNumbers(currentPage, totalPages);

    Widget navButton({
      required IconData icon,
      required String tooltip,
      required VoidCallback? onPressed,
    }) {
      return IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          backgroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade100,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: onPressed == null ? Colors.grey.shade200 : AppTheme.borderHairline,
            ),
          ),
        ),
        icon: Icon(
          icon,
          size: 22,
          color: onPressed == null ? AppTheme.textMuted : AppTheme.textPrimary,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  navButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Página anterior',
                    onPressed: currentPage > 1 ? () => _goToPage(currentPage - 1) : null,
                  ),
                  const SizedBox(width: 6),
                  for (final p in pages)
                    if (p == -1)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '…',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Material(
                            color: p == currentPage ? AppTheme.brandRed : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: p == currentPage ? null : () => _goToPage(p),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: p == currentPage ? AppTheme.brandRed : AppTheme.borderHairline,
                                  ),
                                ),
                                child: Text(
                                  '$p',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: p == currentPage ? Colors.white : AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(width: 6),
                  navButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Próxima página',
                    onPressed: currentPage < totalPages ? () => _goToPage(currentPage + 1) : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Página $currentPage de $totalPages • $totalItems itens',
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductSliverGrid(List<GroupedPantryItem> groups, DateTime now, AppLocalizations l10n) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, AppTheme.maxTextScale);
    final mainAxisExtent = (276 + (textScale - 1.0) * 64).ceilToDouble();

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: mainAxisExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildGridCard(groups[index], now, l10n),
          childCount: groups.length,
        ),
      ),
    );
  }

  /// One product in the list. A product bought on different dates
  /// ("validades") is shown once; tapping it opens its purchases.
  Widget _buildProductCard(GroupedPantryItem group, DateTime now, AppLocalizations l10n) {
    final isGroup = group.isGroup;
    final isExpanded = isGroup && _expandedProductIds.contains(group.product.id);
    final nearestExpiry = group.nearestExpiry;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: nearestExpiry,
      categoryKey: group.product.categoryKey,
    );
    final statusLabel = ExpiryText.status(l10n, now, nearestExpiry);

    final batchIds = group.batches.map((b) => b.item.id).toSet();
    final isFullySelected = batchIds.isNotEmpty && batchIds.every(_selectedItemIds.contains);
    final isPartiallySelected = !isFullySelected && batchIds.any(_selectedItemIds.contains);

    const metaStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: AppTheme.textSecondary,
    );

    void onTap() {
      if (_isSelectionMode) {
        _toggleGroupSelection(group);
      } else if (isGroup) {
        FeedbackService.selection();
        setState(() {
          if (isExpanded) {
            _expandedProductIds.remove(group.product.id);
          } else {
            _expandedProductIds.add(group.product.id);
          }
        });
      } else {
        context.push('/pantry/item/${group.primaryBatch.item.id}');
      }
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: (isFullySelected || isPartiallySelected)
            ? const BorderSide(color: AppTheme.swissRed, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            onLongPress: () {
              if (!_isSelectionMode) {
                _enterSelectionMode(group.batches.first.item.id);
              } else {
                _toggleGroupSelection(group);
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isSelectionMode)
                    Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: _buildSelectionIndicator(isFullySelected, isPartial: isPartiallySelected),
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
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isGroup
                              ? '${_formatGroupQuantity(group, l10n)} • ${l10n.batchDatesCount(group.batchCount)}'
                              : _formatGroupQuantity(group, l10n),
                          style: metaStyle,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              _getLocationIcon(group.primaryBatch.item.location),
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                _formatGroupLocations(group, l10n),
                                style: metaStyle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusBadge(urgency: urgency, label: statusLabel),
                            if (nearestExpiry != null)
                              Text(
                                DateFormat('dd/MM/yyyy').format(nearestExpiry),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_isSelectionMode)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 24),
                      child: Icon(
                        isGroup
                            ? (isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded)
                            : Icons.chevron_right_rounded,
                        size: 30,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Container(
              color: AppTheme.surfaceSunken,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      l10n.batchSectionTitle(group.batchCount),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  for (int i = 0; i < group.batches.length; i++) _buildBatchTile(group.batches[i], i + 1, now, l10n),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _batchFooterButton(
                          icon: Icons.add_circle_outline,
                          label: l10n.batchAddAnother,
                          color: AppTheme.carbonBlack,
                          onPressed: () {
                            ref.read(addProductControllerProvider.notifier).loadFromProduct(group.product);
                            context.push('/add/expiry');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _batchFooterButton(
                          icon: Icons.delete_outline,
                          label: l10n.batchRemoveSideBySide,
                          color: AppTheme.swissRed,
                          onPressed: () => _showBatchRemovalSheet(context, group, l10n),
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

  Widget _batchFooterButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 22, color: color),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w800, fontSize: 16, color: color),
        ),
      ),
    );
  }

  /// One purchase of a grouped product: date, quantity, place, price.
  Widget _buildBatchTile(PantryItemWithProduct batch, int index, DateTime now, AppLocalizations l10n) {
    final expiry = batch.item.expirationDate;
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: expiry,
      categoryKey: batch.product.categoryKey,
    );
    final dateLabel = expiry == null
        ? l10n.statusNoDate
        : '${DateFormat('dd/MM/yyyy').format(expiry)} • ${ExpiryText.status(l10n, now, expiry)}';
    final colors = ExpiryColors.of(urgency);
    final isBatchSelected = _selectedItemIds.contains(batch.item.id);

    final details = [
      l10n.unitCount(batch.item.quantity),
      _getLocationLabel(batch.item.location, l10n),
      if (batch.item.priceCents != null)
        NumberFormat.simpleCurrency(locale: 'pt_BR').format(batch.item.priceCents! / 100),
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isBatchSelected ? AppTheme.swissRed : AppTheme.borderHairline,
          width: isBatchSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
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
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              if (_isSelectionMode) _buildSelectionIndicator(isBatchSelected),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.batchLabel(index),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(colors.icon, size: 18, color: colors.foreground),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            dateLabel,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: urgency == ExpiryUrgency.ok ? AppTheme.textPrimary : colors.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details,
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
              if (!_isSelectionMode) ...[
                IconButton(
                  tooltip: l10n.actionRemove,
                  onPressed: () => _confirmRemoveBatch(context, batch, index, l10n),
                  style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.delete_outline, size: 26, color: AppTheme.swissRed),
                ),
                const Icon(Icons.chevron_right_rounded, size: 26, color: AppTheme.textMuted),
              ],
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

    final statusLabel = ExpiryText.status(l10n, now, nearestExpiry);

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
                  colors: [AppTheme.swissRed.withValues(alpha: 0.04), AppTheme.swissRed.withValues(alpha: 0.01)],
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
                  // Photo area - fixed height so text scaling never squishes or overflows
                  SizedBox(
                    height: 128,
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
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 0.5),
                              ),
                              child: Text(
                                l10n.batchDatesCount(group.batchCount),
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 13,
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
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product name
                          Text(
                            group.product.name,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          // Quantity
                          Text(
                            _formatGroupQuantity(group, l10n),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: AppTheme.textSecondary,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          // Status badge
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: StatusBadge(urgency: urgency, label: statusLabel),
                          ),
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
                  child: _buildSelectionIndicator(isGroupFullySelected, isPartial: isGroupPartiallySelected),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGroupBatchesSheet(BuildContext context, GroupedPantryItem group, DateTime now, AppLocalizations l10n) {
    final theme = Theme.of(context);
    var closing = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      // Rebuilt from the live provider so a purchase removed from inside the
      // sheet disappears from it; once a single purchase is left the product
      // is no longer a group and the sheet closes itself.
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final groups = ref.watch(groupedActivePantryItemsProvider).asData?.value;
          final current = groups == null ? group : groups.where((g) => g.product.id == group.product.id).firstOrNull;
          if (current == null || !current.isGroup) {
            if (!closing) {
              closing = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (ctx.mounted) Navigator.pop(ctx);
              });
            }
            return const SizedBox.shrink();
          }
          return _buildGroupBatchesSheetBody(ctx, current, now, l10n, theme);
        },
      ),
    );
  }

  Widget _buildGroupBatchesSheetBody(
    BuildContext ctx,
    GroupedPantryItem group,
    DateTime now,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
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
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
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
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (group.product.brand != null && group.product.brand!.isNotEmpty)
                        Text(group.product.brand!, style: const TextStyle(fontSize: 16, color: AppTheme.textSecondary)),
                      Text(
                        '${_formatGroupQuantity(group, l10n)} • ${l10n.batchDatesCount(group.batchCount)}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 28),
                  tooltip: l10n.btnClose,
                  style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              l10n.batchSectionTitle(group.batchCount),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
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
              label: l10n.batchAddAnotherLong,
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
              isFiltered ? l10n.homeNoResultsSubtitle : l10n.pantryEmptySubtitle,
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
            else ...[
              BigButton(
                label: l10n.addFirstProduct,
                icon: Icons.add_circle_outline,
                onPressed: () => context.go('/add'),
              ),
              const SizedBox(height: 12),
              BigButton(
                label: l10n.receiptEntryTitle,
                icon: Icons.receipt_long_rounded,
                isPrimary: false,
                onPressed: () => context.push('/add/receipt'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BatchRemovalBottomSheet extends StatefulWidget {
  final GroupedPantryItem group;
  final AppLocalizations l10n;
  final DateTime now;
  final void Function(List<int> selectedIds) onConfirmRemove;

  const _BatchRemovalBottomSheet({
    required this.group,
    required this.l10n,
    required this.now,
    required this.onConfirmRemove,
  });

  @override
  State<_BatchRemovalBottomSheet> createState() => _BatchRemovalBottomSheetState();
}

class _BatchRemovalBottomSheetState extends State<_BatchRemovalBottomSheet> {
  final Set<int> _selectedIds = {};

  void _toggleSelectAll() {
    FeedbackService.selection();
    setState(() {
      if (_selectedIds.length == widget.group.batches.length) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(widget.group.batches.map((b) => b.item.id));
      }
    });
  }

  void _toggleItem(int id) {
    FeedbackService.selection();
    setState(() {
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final now = widget.now;
    final allSelected = widget.group.batches.isNotEmpty && _selectedIds.length == widget.group.batches.length;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: AppTheme.borderHairline, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.delete_outline, color: AppTheme.swissRed, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.batchRemovalSheetTitle,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.carbonBlack,
                        ),
                      ),
                      Text(
                        widget.group.product.name,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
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
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: Text(
                    allSelected ? l10n.bulkDeselectAll : l10n.bulkSelectAll,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.carbonBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.batchRemovalSheetSubtitle,
              style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.group.batches.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final batch = widget.group.batches[index];
                  final isSelected = _selectedIds.contains(batch.item.id);
                  final expiry = batch.item.expirationDate;
                  final urgency = ExpiryStatus.calculateUrgency(
                    today: now,
                    expirationDate: expiry,
                    categoryKey: batch.product.categoryKey,
                  );
                  final dateLabel = expiry == null
                      ? l10n.statusNoDate
                      : '${DateFormat('dd/MM/yyyy').format(expiry)} • ${ExpiryText.status(l10n, now, expiry)}';

                  return Semantics(
                    checked: isSelected,
                    child: InkWell(
                      onTap: () => _toggleItem(batch.item.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.brandRedSoft : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? AppTheme.swissRed : AppTheme.borderHairline,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: isSelected ? AppTheme.swissRed : AppTheme.textMuted,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l10n.batchLabel(index + 1)} • ${l10n.unitCount(batch.item.quantity)}',
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.carbonBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    dateLabel,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: urgency == ExpiryUrgency.expired
                                          ? AppTheme.statusExpired
                                          : AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                      minimumSize: const Size(0, 56),
                      side: const BorderSide(color: AppTheme.borderHairline, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      l10n.btnCancel,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.carbonBlack,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _selectedIds.isEmpty ? null : () => widget.onConfirmRemove(_selectedIds.toList()),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.swissRed,
                      minimumSize: const Size(0, 56),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _selectedIds.isEmpty
                            ? l10n.batchRemoveAction
                            : '${l10n.batchRemoveAction} (${_selectedIds.length})',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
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
    );
  }
}
