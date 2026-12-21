import 'package:intl/intl.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/receipt_import/domain/ncm_category_mapper.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';

/// One receipt line turned into a pantry product the user can review before
/// saving: tidy name, guessed category and place, whole-unit quantity.
class ReceiptItemDraft {
  final ReceiptLine line;
  final bool include;
  final String name;
  final String? brand;
  final String? barcode;
  final String? imageUrl;
  final String? photoPath;
  final String categoryKey;
  final String location;
  final int quantity;
  final String? quantityLabel;

  /// Price of one unit (or of the whole weighed package).
  final int? priceCents;
  final DateTime? expirationDate;

  /// True once the catalog / Open Food Facts gave a real product name.
  final bool matchedCatalog;

  const ReceiptItemDraft({
    required this.line,
    this.include = true,
    required this.name,
    this.brand,
    this.barcode,
    this.imageUrl,
    this.photoPath,
    required this.categoryKey,
    required this.location,
    required this.quantity,
    this.quantityLabel,
    this.priceCents,
    this.expirationDate,
    this.matchedCatalog = false,
  });

  /// Price for the whole line, as the receipt charged it.
  int? get lineTotalCents => line.totalCents ?? (priceCents == null ? null : priceCents! * quantity);

  ReceiptItemDraft copyWith({
    bool? include,
    String? name,
    String? brand,
    String? imageUrl,
    String? photoPath,
    bool clearPhotoPath = false,
    String? categoryKey,
    String? location,
    int? quantity,
    String? quantityLabel,
    DateTime? expirationDate,
    bool clearExpirationDate = false,
    bool? matchedCatalog,
  }) {
    return ReceiptItemDraft(
      line: line,
      include: include ?? this.include,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      barcode: barcode,
      imageUrl: imageUrl ?? this.imageUrl,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      categoryKey: categoryKey ?? this.categoryKey,
      location: location ?? this.location,
      quantity: quantity ?? this.quantity,
      quantityLabel: quantityLabel ?? this.quantityLabel,
      priceCents: priceCents,
      expirationDate: clearExpirationDate ? null : (expirationDate ?? this.expirationDate),
      matchedCatalog: matchedCatalog ?? this.matchedCatalog,
    );
  }

  factory ReceiptItemDraft.fromLine(ReceiptLine line) {
    final name = ReceiptNames.tidy(line.description);
    final category = AppCategories.guessFromName(name) ??
        NcmCategoryMapper.categoryForNcm(line.ncm) ??
        AppCategories.defaultCategory.key;

    final int quantity;
    final String? label;
    final int? price;
    if (line.isMeasured) {
      // 0,532 kg of bananas is one item, with the weight as its label.
      quantity = 1;
      label = ReceiptNames.formatAmount(line.quantity, line.unit);
      price = line.totalCents ?? line.unitPriceCents;
    } else {
      quantity = line.quantity.round().clamp(1, 999);
      label = ReceiptNames.sizeFrom(line.description);
      price = line.unitPriceCents ??
          (line.totalCents == null ? null : (line.totalCents! / line.quantity).round());
    }

    return ReceiptItemDraft(
      line: line,
      name: name,
      barcode: line.gtin,
      categoryKey: category,
      location: AppCategories.defaultLocationFor(category),
      quantity: quantity,
      quantityLabel: label,
      priceCents: price,
    );
  }

  /// Stores often print the same product on two lines (scanned twice): those
  /// become one line with the quantities added up.
  static List<ReceiptLine> mergeDuplicates(List<ReceiptLine> lines) {
    final merged = <String, ReceiptLine>{};
    for (final l in lines) {
      final key = '${l.code ?? ''}|${l.description.toUpperCase()}|${l.unit}|${l.unitPriceCents}';
      final prev = merged[key];
      if (prev == null) {
        merged[key] = l;
      } else {
        merged[key] = ReceiptLine(
          description: prev.description,
          code: prev.code,
          quantity: prev.quantity + l.quantity,
          unit: prev.unit,
          unitPriceCents: prev.unitPriceCents,
          totalCents: (prev.totalCents == null && l.totalCents == null)
              ? null
              : (prev.totalCents ?? 0) + (l.totalCents ?? 0),
          ncm: prev.ncm ?? l.ncm,
        );
      }
    }
    return merged.values.toList();
  }
}

/// Turns receipt shorthand ("LEITE UHT INT ITALAC 1L") into readable names.
class ReceiptNames {
  ReceiptNames._();

  static final _sizeToken = RegExp(
    r'^(\d+(?:[.,]\d+)?)(KG|G|GR|MG|ML|L|LT|UN|UND)$',
    caseSensitive: false,
  );

  /// Grocery words that receipts print without accents.
  static const Map<String, String> _accents = {
    'feijao': 'feijão', 'pao': 'pão', 'paes': 'pães', 'macarrao': 'macarrão',
    'acucar': 'açúcar', 'cafe': 'café', 'file': 'filé', 'limao': 'limão',
    'mamao': 'mamão', 'melao': 'melão', 'sabao': 'sabão', 'algodao': 'algodão',
    'requeijao': 'requeijão', 'frances': 'francês', 'oleo': 'óleo', 'agua': 'água',
    'maca': 'maçã', 'macas': 'maçãs', 'pessego': 'pêssego', 'acai': 'açaí',
    'abobora': 'abóbora', 'brocolis': 'brócolis', 'pure': 'purê', 'linguica': 'linguiça',
    'mucarela': 'muçarela', 'po': 'pó', 'higienico': 'higiênico', 'oregano': 'orégano',
    'cha': 'chá', 'pimentao': 'pimentão', 'camarao': 'camarão', 'graos': 'grãos',
    'uht': 'UHT',
  };

  /// Unit words printed on their own ("BANANA PRATA KG"): noise in a name.
  static const Set<String> _bareUnits = {'KG', 'UN', 'UND', 'GR', 'PCT'};

  /// Sentence case, single spaces, sizes written the usual way:
  /// "LEITE UHT INT ITALAC 1L" → "Leite UHT int italac 1 L".
  static String tidy(String raw) {
    final words = raw.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    while (words.length > 1 && _bareUnits.contains(words.last.toUpperCase())) {
      words.removeLast();
    }
    if (words.isEmpty) return raw.trim();
    final out = <String>[];
    for (final w in words) {
      final size = _sizeToken.firstMatch(w);
      if (size != null) {
        out.add('${size.group(1)} ${_unitLabel(size.group(2)!)}');
      } else {
        final lower = w.toLowerCase();
        out.add(_accents[lower] ?? lower);
      }
    }
    final s = out.join(' ');
    return s[0].toUpperCase() + s.substring(1);
  }

  /// The package size printed in the description, if any ("… 500G" → "500 g").
  static String? sizeFrom(String description) {
    for (final w in description.trim().split(RegExp(r'\s+')).reversed) {
      final m = _sizeToken.firstMatch(w);
      if (m != null && !const {'UN', 'UND'}.contains(m.group(2)!.toUpperCase())) {
        return '${m.group(1)} ${_unitLabel(m.group(2)!)}';
      }
    }
    return null;
  }

  /// "0.532" + "KG" → "0,532 kg".
  static String formatAmount(double amount, String unit) {
    final f = NumberFormat('#,##0.###', 'pt_BR');
    return '${f.format(amount)} ${_unitLabel(unit)}';
  }

  static String _unitLabel(String unit) {
    switch (unit.toUpperCase()) {
      case 'KG':
        return 'kg';
      case 'G':
      case 'GR':
        return 'g';
      case 'MG':
        return 'mg';
      case 'ML':
        return 'ml';
      case 'L':
      case 'LT':
        return 'L';
      default:
        return unit.toLowerCase();
    }
  }
}
