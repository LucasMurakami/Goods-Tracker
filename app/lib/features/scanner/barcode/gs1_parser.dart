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

    // 3. Raw GS1 element string, as GS1 DataMatrix / GS1-128 deliver it:
    //    optional symbology id or FNC1, then "01" + 14 digits, maybe "17…".
    if (gtin == null) {
      final element = RegExp(r'^(?:\][A-Za-z]\d)??01(\d{14})').firstMatch(raw.trim());
      if (element != null) {
        gtin = element.group(1);
        expiry ??= _expiryFromElements(raw.trim().substring(element.end));
      }
    }

    // 4. Plain standard 8/12/13/14 digit barcode
    if (gtin == null && RegExp(r'^\d{8,14}$').hasMatch(raw.trim())) {
      gtin = raw.trim();
    }

    return Gs1ParseResult(gtin: gtin, expirationDate: expiry);
  }

  /// The product code to look up for a scanned value, or null when the value
  /// is not a trustworthy product code. A blurry or tilted EAN-13 sometimes
  /// decodes as a few digits of another symbology; those fail the check digit
  /// and are ignored, so the camera keeps looking instead of opening the form
  /// with a wrong code.
  static String? productCode(String raw) {
    final gtin = parse(raw).gtin;
    if (gtin == null || !isValidGtin(gtin)) return null;
    return gtin;
  }

  /// GTIN-8/12/13/14 with a correct check digit.
  static bool isValidGtin(String code) {
    if (!RegExp(r'^\d+$').hasMatch(code)) return false;
    if (![8, 12, 13, 14].contains(code.length)) return false;
    if (RegExp(r'^0+$').hasMatch(code)) return false;
    final digits = code.split('').map(int.parse).toList();
    final check = digits.removeLast();
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      // Weights alternate 3,1,3… counting from the digit next to the check digit.
      final weight = (digits.length - i) % 2 == 1 ? 3 : 1;
      sum += digits[i] * weight;
    }
    return (10 - sum % 10) % 10 == check;
  }

  /// Walks the GS1 fields after the GTIN (17 = expiry, 10 = lot, 21 = serial;
  /// variable-length fields end at an FNC1 / GS character) to find AI 17.
  static DateTime? _expiryFromElements(String rest) {
    var s = rest;
    while (s.isNotEmpty) {
      if (s.startsWith('')) {
        s = s.substring(1);
        continue;
      }
      final ai17 = RegExp(r'^17(\d{6})').firstMatch(s);
      if (ai17 != null) return _parseYyMmDd(ai17.group(1)!);
      if (s.startsWith('10') || s.startsWith('21')) {
        final end = s.indexOf('');
        if (end < 0) return null;
        s = s.substring(end + 1);
        continue;
      }
      return null;
    }
    return null;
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
