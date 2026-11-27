import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

class AddProductDraft {
  final String? barcode;
  final String name;
  final String? brand;
  final String? quantityLabel;
  final String? imageUrl;
  final String? photoPath;
  final String categoryKey;
  final DateTime? expirationDate;
  final int quantity;
  final int? priceCents;
  final String location;
  final DateTime? lastPriceDate;
  final int? lastPriceCents;

  /// True once the user picked a storage place by hand; until then the place
  /// follows the category (dairy → fridge, frozen → freezer…).
  final bool locationChosen;

  const AddProductDraft({
    this.barcode,
    this.name = '',
    this.brand,
    this.quantityLabel,
    this.imageUrl,
    this.photoPath,
    this.categoryKey = 'other',
    this.expirationDate,
    this.quantity = 1,
    this.priceCents,
    this.location = 'pantry',
    this.lastPriceDate,
    this.lastPriceCents,
    this.locationChosen = false,
  });

  AddProductDraft copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? quantityLabel,
    bool clearQuantityLabel = false,
    String? imageUrl,
    String? photoPath,
    bool clearPhotoPath = false,
    String? categoryKey,
    DateTime? expirationDate,
    bool clearExpirationDate = false,
    int? quantity,
    int? priceCents,
    bool clearPriceCents = false,
    String? location,
    DateTime? lastPriceDate,
    int? lastPriceCents,
    bool? locationChosen,
  }) {
    return AddProductDraft(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      quantityLabel: clearQuantityLabel ? null : (quantityLabel ?? this.quantityLabel),
      imageUrl: imageUrl ?? this.imageUrl,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      categoryKey: categoryKey ?? this.categoryKey,
      expirationDate: clearExpirationDate ? null : (expirationDate ?? this.expirationDate),
      quantity: quantity ?? this.quantity,
      priceCents: clearPriceCents ? null : (priceCents ?? this.priceCents),
      location: location ?? this.location,
      lastPriceDate: lastPriceDate ?? this.lastPriceDate,
      lastPriceCents: lastPriceCents ?? this.lastPriceCents,
      locationChosen: locationChosen ?? this.locationChosen,
    );
  }
}

class AddProductController extends Notifier<AddProductDraft> {
  @override
  AddProductDraft build() => const AddProductDraft();

  void setBarcode(String barcode) => state = state.copyWith(barcode: barcode);
  /// Stores the name tidied up: trimmed, first letter in upper case
  /// ("cafe" → "Cafe"), so the pantry list looks consistent.
  void setName(String name) => state = state.copyWith(name: tidyName(name));

  static String tidyName(String name) {
    final t = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }
  void setBrand(String? brand) => state = state.copyWith(brand: brand);
  void setQuantityLabel(String? label) {
    if (label == null || label.trim().isEmpty) {
      state = state.copyWith(clearQuantityLabel: true);
    } else {
      state = state.copyWith(quantityLabel: label.trim());
    }
  }
  void setImageUrl(String? url) => state = state.copyWith(imageUrl: url);
  void setPhotoPath(String? path) {
    if (path == null || path.isEmpty) {
      state = state.copyWith(clearPhotoPath: true);
    } else {
      state = state.copyWith(photoPath: path);
    }
  }
  /// Sets the category and, unless the user already chose a place, moves the
  /// suggested storage place along with it (dairy → fridge, frozen → freezer).
  void setCategory(String categoryKey) => state = state.copyWith(
        categoryKey: categoryKey,
        location: state.locationChosen ? null : AppCategories.defaultLocationFor(categoryKey),
      );
  void setExpirationDate(DateTime? date) {
    if (date == null) {
      state = state.copyWith(clearExpirationDate: true);
    } else {
      state = state.copyWith(expirationDate: date);
    }
  }
  void setQuantity(int qty) => state = state.copyWith(quantity: qty > 0 ? qty : 1);
  void setPriceCents(int? cents) => state = state.copyWith(priceCents: cents);
  void setLocation(String loc) => state = state.copyWith(location: loc, locationChosen: true);
  void setLastPrice(int? cents, DateTime? date) =>
      state = state.copyWith(lastPriceCents: cents, lastPriceDate: date);
  void reset() => state = const AddProductDraft();

  /// Retains the product attributes (name, barcode, brand, image, photo, category, packaging unit, location)
  /// while resetting batch-specific details (expiration date, quantity, price) so a user can
  /// register another batch without re-entering the product.
  void resetForNewBatch() {
    state = state.copyWith(
      clearExpirationDate: true,
      quantity: 1,
      clearPriceCents: true,
    );
  }

  /// Pre-fills the draft with an existing product so a user can register a new batch/date
  /// directly from the pantry without scanning or typing product info again.
  void loadFromProduct(Product product) {
    state = AddProductDraft(
      barcode: product.barcode,
      name: product.name,
      brand: product.brand,
      quantityLabel: product.quantityLabel,
      imageUrl: product.imageUrl,
      photoPath: product.photoPath,
      categoryKey: product.categoryKey ?? 'other',
      location: AppCategories.defaultLocationFor(product.categoryKey),
      quantity: 1,
    );
  }
}

final addProductControllerProvider =
    NotifierProvider<AddProductController, AddProductDraft>(AddProductController.new);
