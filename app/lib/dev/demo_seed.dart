import 'package:flutter/foundation.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';

/// Developer-only sample pantry, used to review the UI on an emulator.
///
/// Enabled only in debug builds launched with `--dart-define=DEMO_DATA=true`,
/// and only when the pantry is still empty. Never runs in release builds.
class DemoSeed {
  DemoSeed._();

  static const bool enabled = bool.fromEnvironment('DEMO_DATA');

  static Future<void> seedIfEmpty(PantryRepository repo) async {
    if (!kDebugMode || !enabled) return;
    final existing = await repo.watchActiveItems().first;
    if (existing.isNotEmpty) return;

    final today = DateTime.now();
    DateTime inDays(int d) => DateTime(today.year, today.month, today.day).add(Duration(days: d));

    final samples = <({
      String name,
      String? brand,
      String? label,
      String category,
      int qty,
      int? days,
      String location,
      int? price,
    })>[
      (name: 'Iogurte Natural', brand: 'Nestlé', label: '170 g', category: 'dairy', qty: 4, days: 0, location: 'fridge', price: 399),
      (name: 'Pão de Forma', brand: 'Pullman', label: '500 g', category: 'bakery', qty: 1, days: 1, location: 'pantry', price: 899),
      (name: 'Queijo Mussarela', brand: null, label: '200 g', category: 'dairy', qty: 1, days: 4, location: 'fridge', price: 1290),
      (name: 'Arroz Branco Tipo 1', brand: 'Tio João', label: '5 kg', category: 'grains', qty: 1, days: 240, location: 'pantry', price: 2790),
      (name: 'Feijão Carioca', brand: 'Camil', label: '1 kg', category: 'grains', qty: 2, days: 180, location: 'pantry', price: 849),
      (name: 'Molho de Tomate', brand: 'Quero', label: '340 g', category: 'canned', qty: 3, days: 20, location: 'pantry', price: 299),
      (name: 'Frango em Cubos', brand: 'Sadia', label: '1 kg', category: 'frozen', qty: 1, days: 60, location: 'freezer', price: 2199),
      (name: 'Sabonete', brand: 'Dove', label: '90 g', category: 'hygiene', qty: 6, days: null, location: 'lavabo', price: 349),
    ];

    // Two batches of the same milk (same barcode), to exercise grouped batches.
    const milkBarcode = '7898080640000';
    await repo.addProductAndItem(
      name: 'Leite Integral',
      brand: 'Italac',
      quantityLabel: '1 L',
      categoryKey: 'dairy',
      barcode: milkBarcode,
      quantity: 2,
      priceCents: 549,
      expirationDate: inDays(-1),
      location: 'fridge',
    );
    await repo.addProductAndItem(
      name: 'Leite Integral',
      barcode: milkBarcode,
      quantity: 6,
      expirationDate: inDays(25),
      location: 'pantry',
    );

    for (final s in samples) {
      await repo.addProductAndItem(
        name: s.name,
        brand: s.brand,
        quantityLabel: s.label,
        categoryKey: s.category,
        quantity: s.qty,
        priceCents: s.price,
        expirationDate: s.days == null ? null : inDays(s.days!),
        location: s.location,
      );
    }
  }
}
