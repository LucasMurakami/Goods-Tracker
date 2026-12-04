import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final pantryRepositoryProvider = Provider<PantryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return PantryRepository(db, clock: ref.watch(clockProvider));
});

// Location filter: 'all' | 'pantry' | 'fridge' | 'freezer' | 'lavabo'
class PantryLocationFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) => state = filter;
}

final pantryLocationFilterProvider = NotifierProvider<PantryLocationFilterNotifier, String>(
  PantryLocationFilterNotifier.new,
);

// Category filter: 'all' | 'dairy' | 'beverages' | 'grains' | etc.
class PantryCategoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setCategory(String category) => state = category;
}

final pantryCategoryFilterProvider = NotifierProvider<PantryCategoryFilterNotifier, String>(
  PantryCategoryFilterNotifier.new,
);

// Search query
class PantrySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query.trim();
  void clear() => state = '';
}

final pantrySearchQueryProvider = NotifierProvider<PantrySearchQueryNotifier, String>(PantrySearchQueryNotifier.new);

// View Mode: 'list' | 'grid' (Persisted in SharedPreferences)
class PantryViewModeNotifier extends Notifier<String> {
  static const _prefKey = 'pantry_view_mode';

  @override
  String build() {
    _load();
    return 'list';
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && (saved == 'list' || saved == 'grid')) {
      state = saved;
    }
  }

  Future<void> setViewMode(String mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, mode);
  }
}

final pantryViewModeProvider = NotifierProvider<PantryViewModeNotifier, String>(PantryViewModeNotifier.new);

/// Live item counts for each storage location.
class LocationItemCounts {
  final int total;
  final int pantry;
  final int fridge;
  final int freezer;
  final int lavabo;

  const LocationItemCounts({this.total = 0, this.pantry = 0, this.fridge = 0, this.freezer = 0, this.lavabo = 0});

  int countFor(String key) {
    switch (key) {
      case 'pantry':
        return pantry;
      case 'fridge':
        return fridge;
      case 'freezer':
        return freezer;
      case 'lavabo':
        return lavabo;
      case 'all':
      default:
        return total;
    }
  }
}

final allActivePantryItemsStreamProvider = StreamProvider<List<PantryItemWithProduct>>((ref) {
  final repo = ref.watch(pantryRepositoryProvider);
  return repo.watchActiveItems();
});

final pantryLocationCountsProvider = Provider<LocationItemCounts>((ref) {
  final allItemsAsync = ref.watch(allActivePantryItemsStreamProvider);
  return allItemsAsync.when(
    data: (items) {
      int pantry = 0;
      int fridge = 0;
      int freezer = 0;
      int lavabo = 0;
      for (final it in items) {
        switch (it.item.location) {
          case 'pantry':
            pantry++;
            break;
          case 'fridge':
            fridge++;
            break;
          case 'freezer':
            freezer++;
            break;
          case 'lavabo':
            lavabo++;
            break;
        }
      }
      return LocationItemCounts(total: items.length, pantry: pantry, fridge: fridge, freezer: freezer, lavabo: lavabo);
    },
    loading: () => const LocationItemCounts(),
    error: (err, stack) => const LocationItemCounts(),
  );
});

/// The pantry list after the location, category and search filters.
///
/// Filters the one live list in memory instead of opening a new database
/// query per keystroke: results follow the typing at once, without the list
/// flashing a loading spinner between letters.
final activePantryItemsProvider = Provider<AsyncValue<List<PantryItemWithProduct>>>((ref) {
  final locFilter = ref.watch(pantryLocationFilterProvider);
  final catFilter = ref.watch(pantryCategoryFilterProvider);
  final search = PantrySearch(ref.watch(pantrySearchQueryProvider));

  return ref.watch(allActivePantryItemsStreamProvider).whenData((items) {
    return items.where((it) {
      if (locFilter != 'all' && it.item.location != locFilter) return false;
      if (catFilter != 'all' && it.product.categoryKey != catFilter) return false;
      return search.matches(it);
    }).toList();
  });
});

/// Search over the pantry that forgives accents and case ("feijao" finds
/// "Feijão") and needs every typed word to match: the product name, brand,
/// barcode, category name, or the start of a word that describes the
/// category ("lati" finds milk). Category words only count from their start,
/// so a short fragment like "ar" does not match half the pantry.
class PantrySearch {
  final List<String> _words;

  PantrySearch(String query)
    : _words = AppCategories.normalize(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  bool get isEmpty => _words.isEmpty;

  bool matches(PantryItemWithProduct it) {
    if (_words.isEmpty) return true;
    final product = it.product;
    final text = AppCategories.normalize(
      [product.name, product.brand ?? '', AppCategories.labelFor(product.categoryKey)].join(' '),
    );
    final barcode = product.barcode ?? '';
    final categoryWords = AppCategories.normalize(AppCategories.keywordsFor(product.categoryKey)).split(' ');
    return _words.every(
      (w) =>
          text.contains(w) ||
          (barcode.isNotEmpty && barcode.contains(w)) ||
          (w.length >= 3 && categoryWords.any((k) => k.startsWith(w))),
    );
  }
}

/// How the pantry list is ordered: 'expiry' (what expires first, with the
/// "Use primeiro" shelf on top) or 'name' (A–Z). Persisted.
class PantrySortNotifier extends Notifier<String> {
  static const _prefKey = 'pantry_sort';

  @override
  String build() {
    _load();
    return 'expiry';
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved == 'expiry' || saved == 'name') state = saved!;
  }

  Future<void> setSort(String sort) async {
    state = sort;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, sort);
  }
}

final pantrySortProvider = NotifierProvider<PantrySortNotifier, String>(PantrySortNotifier.new);

/// Represents a product along with all its active inventory batches.
class GroupedPantryItem {
  final Product product;
  final Category? category;

  /// All active batches for this product, sorted soonest to expire first (null expiration last).
  final List<PantryItemWithProduct> batches;

  GroupedPantryItem({required this.product, this.category, required this.batches});

  /// Total unit count across all batches of this product.
  int get totalQuantity => batches.fold(0, (sum, b) => sum + b.item.quantity);

  /// True if there is more than 1 distinct batch registered for this product.
  bool get isGroup => batches.length > 1;

  /// Count of distinct batches.
  int get batchCount => batches.length;

  /// Batch closest to expiration (primary reference for status badges & sorting).
  PantryItemWithProduct get primaryBatch => batches.first;

  /// Nearest expiration date among all batches.
  DateTime? get nearestExpiry => primaryBatch.item.expirationDate;

  /// Set of distinct storage locations where batches of this product are kept.
  Set<String> get locations => batches.map((b) => b.item.location).toSet();
}

/// Provider that aggregates active pantry items grouped by product.
final groupedActivePantryItemsProvider = Provider<AsyncValue<List<GroupedPantryItem>>>((ref) {
  final itemsAsync = ref.watch(activePantryItemsProvider);
  final sort = ref.watch(pantrySortProvider);
  return itemsAsync.whenData((items) {
    if (items.isEmpty) return const [];

    final map = <int, List<PantryItemWithProduct>>{};
    for (final it in items) {
      map.putIfAbsent(it.product.id, () => []).add(it);
    }

    final groups = map.values.map((groupBatches) {
      // Sort batches: soonest to expire first, null expiration last
      final sorted = [...groupBatches]
        ..sort((a, b) {
          final expA = a.item.expirationDate;
          final expB = b.item.expirationDate;
          if (expA == null && expB == null) return 0;
          if (expA == null) return 1;
          if (expB == null) return -1;
          return expA.compareTo(expB);
        });

      return GroupedPantryItem(product: sorted.first.product, category: sorted.first.category, batches: sorted);
    }).toList();

    if (sort == 'name') {
      // A–Z the way people read it: "Água" next to "Açúcar", not after "Z".
      groups.sort((a, b) {
        final byName = AppCategories.normalize(a.product.name).compareTo(AppCategories.normalize(b.product.name));
        return byName != 0 ? byName : a.product.name.compareTo(b.product.name);
      });
      return groups;
    }

    // Sort groups so the ones with batches expiring soonest appear first
    groups.sort((a, b) {
      final expA = a.nearestExpiry;
      final expB = b.nearestExpiry;
      if (expA == null && expB == null) return 0;
      if (expA == null) return 1;
      if (expB == null) return -1;
      return expA.compareTo(expB);
    });

    return groups;
  });
});

// Selection mode state for coordinating with root navigation dock
class PantrySelectionModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setSelectionMode(bool value) => state = value;
}

final pantrySelectionModeProvider = NotifierProvider<PantrySelectionModeNotifier, bool>(
  PantrySelectionModeNotifier.new,
);

// Active alerts count for badge notification on the Avisos tab icon.
// Uses the unfiltered stream: the badge must not change when the user
// searches or filters the pantry list.
final activeAlertsCountProvider = Provider<int>((ref) {
  final clock = ref.watch(clockProvider);
  final now = clock.now();
  final itemsAsync = ref.watch(allActivePantryItemsStreamProvider);
  final items = itemsAsync.asData?.value ?? const [];
  int count = 0;
  for (final it in items) {
    final urgency = ExpiryStatus.calculateUrgency(
      today: now,
      expirationDate: it.item.expirationDate,
      categoryKey: it.product.categoryKey,
    );
    if (urgency == ExpiryUrgency.expired || urgency == ExpiryUrgency.urgent || urgency == ExpiryUrgency.attention) {
      count++;
    }
  }
  return count;
});
