import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/core/db/database.dart';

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
    );
  }
}

class AddProductController extends Notifier<AddProductDraft> {
  @override
  AddProductDraft build() => const AddProductDraft();

  void setBarcode(String barcode) => state = state.copyWith(barcode: barcode);
  void setName(String name) => state = state.copyWith(name: name);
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
  void setCategory(String categoryKey) => state = state.copyWith(categoryKey: categoryKey);
  void setExpirationDate(DateTime? date) {
    if (date == null) {
      state = state.copyWith(clearExpirationDate: true);
    } else {
      state = state.copyWith(expirationDate: date);
    }
  }
  void setQuantity(int qty) => state = state.copyWith(quantity: qty > 0 ? qty : 1);
  void setPriceCents(int? cents) => state = state.copyWith(priceCents: cents);
  void setLocation(String loc) => state = state.copyWith(location: loc);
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
      quantity: 1,
    );
  }
}

final addProductControllerProvider =
    NotifierProvider<AddProductController, AddProductDraft>(AddProductController.new);
