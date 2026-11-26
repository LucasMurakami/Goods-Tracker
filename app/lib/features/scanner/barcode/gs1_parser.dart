class Gs1ParseResult {
  final String? gtin;
  final DateTime? expirationDate;

  Gs1ParseResult({this.gtin, this.expirationDate});
}

class Gs1Parser {
  Gs1Parser._();

  /// Parses GS1 strings (e.g. from 2D DataMatrix or GS1 Digital Link URLs)
  /// Checks for AI 01 (GTIN) and AI 17 (Expiry date: YYMMDD).
  static Gs1ParseResult parse(String raw) {
    String? gtin;
    DateTime? expiry;

    // 1. Digital Link URL pattern (e.g., .../01/07891000412855/17/261231...)
    final urlRegex = RegExp(r'/01/(\d{8,14})');
    final matchGtin = urlRegex.firstMatch(raw);
    if (matchGtin != null) {
      gtin = matchGtin.group(1);
    }

    final urlExpiryRegex = RegExp(r'/17/(\d{6})');
    final matchExpiry = urlExpiryRegex.firstMatch(raw);
    if (matchExpiry != null) {
      expiry = _parseYyMmDd(matchExpiry.group(1)!);
    }

    // 2. Bracketed or parenthesized GS1 string (e.g. (01)07891000412855(17)261231)
    if (gtin == null) {
      final parenGtin = RegExp(r'\(01\)(\d{8,14})').firstMatch(raw);
      if (parenGtin != null) {
        gtin = parenGtin.group(1);
      }
    }

    if (expiry == null) {
      final parenExpiry = RegExp(r'\(17\)(\d{6})').firstMatch(raw);
      if (parenExpiry != null) {
        expiry = _parseYyMmDd(parenExpiry.group(1)!);
      }
    }

    // 3. Plain standard 8/12/13/14 digit barcode
    if (gtin == null && RegExp(r'^\d{8,14}$').hasMatch(raw.trim())) {
      gtin = raw.trim();
    }

    return Gs1ParseResult(gtin: gtin, expirationDate: expiry);
  }

  static DateTime? _parseYyMmDd(String str) {
    if (str.length != 6) return null;
    final yy = int.tryParse(str.substring(0, 2));
    final mm = int.tryParse(str.substring(2, 4));
    final dd = int.tryParse(str.substring(4, 6));

    if (yy == null || mm == null || dd == null) return null;
    if (mm < 1 || mm > 12) return null;

    final year = 2000 + yy;
    // In GS1, day '00' signifies the end of the month
    if (dd == 0) {
      final nextMonth = mm == 12 ? DateTime(year + 1, 1, 1) : DateTime(year, mm + 1, 1);
      return nextMonth.subtract(const Duration(days: 1));
    }

    return DateTime(year, mm, dd);
  }
}
