import 'package:dispensa_livre/features/scanner/barcode/gs1_parser.dart';

/// A purchase read from a Brazilian consumer receipt (NFC-e).
class Receipt {
  /// The 44-digit access key ("chave de acesso"); null when the portal page
  /// did not show it.
  final String? accessKey;
  final String? storeName;
  final DateTime? issuedAt;
  final List<ReceiptLine> lines;

  const Receipt({this.accessKey, this.storeName, this.issuedAt, required this.lines});

  int get totalCents => lines.fold(0, (sum, l) => sum + (l.totalCents ?? 0));
}

/// One line of the receipt, exactly as the store printed it.
class ReceiptLine {
  /// Description as printed ("LEITE UHT INTEGRAL ITALAC 1L").
  final String description;

  /// The store's product code. Often the barcode (GTIN), sometimes an internal
  /// code; see [gtin].
  final String? code;

  /// Amount bought: whole for units, fractional for weighed goods (0.532 kg).
  final double quantity;

  /// Unit as printed by the store: UN, KG, L, PCT, CX…
  final String unit;
  final int? unitPriceCents;
  final int? totalCents;

  /// Optional 8-digit Mercosul NCM code (present in NF-e XML and DANFE PDFs).
  final String? ncm;

  const ReceiptLine({
    required this.description,
    this.code,
    required this.quantity,
    required this.unit,
    this.unitPriceCents,
    this.totalCents,
    this.ncm,
  });

  /// The code, when it is a valid GTIN-8/12/13/14 (check digit verified), so
  /// it can be looked up like a scanned barcode.
  String? get gtin {
    final c = code?.trim();
    if (c == null || !isValidGtin(c)) return null;
    return c;
  }

  /// True for goods sold by weight or volume (bananas by the kilo): those are
  /// one package in the pantry, with the amount kept as a label.
  bool get isMeasured {
    const measured = {'KG', 'G', 'GR', 'L', 'LT', 'ML'};
    return measured.contains(unit.toUpperCase()) || quantity != quantity.roundToDouble();
  }

  static bool isValidGtin(String code) => Gs1Parser.isValidGtin(code);
}
