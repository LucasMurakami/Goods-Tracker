class ExpiryCandidate {
  final DateTime date;
  final int confidence; // score
  final String rawText;

  ExpiryCandidate({required this.date, required this.confidence, required this.rawText});
}

class ExpiryParseResult {
  final DateTime? date;
  final bool hasHighConfidence;
  final List<ExpiryCandidate> candidates;

  ExpiryParseResult({this.date, this.hasHighConfidence = false, this.candidates = const []});
}

class ExpiryDateParser {
  ExpiryDateParser._();

  static const List<String> positiveKeywords = [
    'VAL', 'VALIDADE', 'VENC', 'VENCIMENTO', 'CONSUMIR ATE', 'CONSUMIR ATÉ', 'EXP', 'BEST BEFORE', 'BB',
    'VAI', 'VA1', 'VA|', 'VL'
  ];

  static const List<String> negativeKeywords = [
    'FAB', 'FABRICACAO', 'FABRICAÇÃO', 'FABR', 'LOTE', 'LOT', 'LT'
  ];

  static const Map<String, int> monthMap = {
    'JAN': 1, 'FEV': 2, 'FEB': 2, 'MAR': 3, 'ABR': 4, 'APR': 4,
    'MAI': 5, 'MAY': 5, 'JUN': 6, 'JUL': 7, 'AGO': 8, 'AUG': 8,
    'SET': 9, 'SEP': 9, 'OUT': 10, 'OCT': 10, 'NOV': 11, 'DEZ': 12, 'DEC': 12
  };

  /// Normalizes common OCR misread characters (O->0, I/l->1, S->5, B->8) in digit-like strings
  static String normalizeOcrDigits(String token) {
    return token
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[Il]'), '1')
        .replaceAll(RegExp(r'[Ss]'), '5')
        .replaceAll(RegExp(r'[Bb]'), '8')
        .replaceAll(RegExp(r'[Zz]'), '2');
  }

  static String normalizeKeywords(String text) {
    return text
        .replaceAllMapped(RegExp(r'(\d+)\|(\d+)'), (m) => '${m.group(1)}/${m.group(2)}')
        .replaceAllMapped(RegExp(r'(\d+)\\(\d+)'), (m) => '${m.group(1)}/${m.group(2)}')
        .replaceAll(RegExp(r'\bV\s+A\s+L\b', caseSensitive: false), 'VAL')
        .replaceAll(RegExp(r'\bF\s+A\s+B\b', caseSensitive: false), 'FAB')
        .replaceAll(RegExp(r'\b(VAI|VA1|VA\|)\b', caseSensitive: false), 'VAL')
        .replaceAll(RegExp(r'\bV[:\.\-]\s*', caseSensitive: false), 'VAL ')
        .replaceAll(RegExp(r'\bF[:\.\-]\s*', caseSensitive: false), 'FAB ');
  }

  static ExpiryParseResult parse(String fullText) {
    final rawLines = fullText.toUpperCase().split(RegExp(r'[\r\n]+'));
    final candidates = <ExpiryCandidate>[];

    for (var i = 0; i < rawLines.length; i++) {
      var line = rawLines[i].trim();
      if (line.isEmpty) continue;

      line = normalizeKeywords(line);

      final hasPositive = positiveKeywords.any((kw) => line.contains(kw));
      final hasNegative = negativeKeywords.any((kw) => line.contains(kw));

      // 1. Check for month name abbreviations (e.g., 15 JUL 26 or JUL 26)
      for (final entry in monthMap.entries) {
        final mName = entry.key;
        final mNum = entry.value;

        // Pattern: (DD) MMM (YY or YYYY)
        final monthRegex = RegExp(
          r'(?:(\d{1,2})[\/\.\-\s\\\|]+)?' + mName + r'[\/\.\-\s\\\|]+(\d{2,4})',
        );
        for (final match in monthRegex.allMatches(line)) {
          final dStr = match.group(1);
          final yStr = match.group(2);
          if (yStr != null) {
            var y = int.tryParse(yStr);
            if (y != null) {
              if (y < 100) y += 2000;
              if (y >= 2020 && y <= 2045) {
                final d = dStr != null ? int.tryParse(dStr) : null;
                DateTime date;
                if (d != null && d >= 1 && d <= 31) {
                  date = DateTime(y, mNum, d);
                } else {
                  // Last day of month
                  final nextMonth = mNum == 12 ? DateTime(y + 1, 1, 1) : DateTime(y, mNum + 1, 1);
                  date = nextMonth.subtract(const Duration(days: 1));
                }

                int score = 65;
                if (hasPositive) score += 35;
                if (hasNegative) score -= 30;
                candidates.add(ExpiryCandidate(date: date, confidence: score, rawText: match.group(0)!));
              }
            }
          }
        }
      }

      // 2. Pre-process line with OCR letter normalization for digit groups
      // Example: 'VAL I5/O7/26' -> 'VAL 15/07/26'
      final normalizedLine = line.splitMapJoin(
        RegExp(r'[A-Za-z0-9]+[\/\.\-\s\\\|][A-Za-z0-9]+[\/\.\-\s\\\|][A-Za-z0-9]+'),
        onMatch: (m) => normalizeOcrDigits(m.group(0)!),
        onNonMatch: (n) => n,
      );

      // Also normalize lines that start with VAL/VAI/etc followed by letters/digits
      final valCleanedLine = normalizedLine.replaceAllMapped(
        RegExp(r'(VAL|VALIDADE|VENC|EXP|VAI|VA1)[\s:\.]*([A-Za-z0-9\/\.\-\s\\\|]+)'),
        (m) => 'VAL ${normalizeOcrDigits(m.group(2)!)}',
      );

      // Check standard date patterns: DD/MM/YYYY, DD/MM/YY, DD.MM.YY, DD-MM-YY, DD MM YY
      final dateRegex = RegExp(r'\b(\d{1,2})[\/\.\-\s\\\|](\d{1,2})[\/\.\-\s\\\|](\d{2,4})\b');
      for (final match in dateRegex.allMatches(valCleanedLine)) {
        final d = int.tryParse(match.group(1)!);
        final m = int.tryParse(match.group(2)!);
        var y = int.tryParse(match.group(3)!);

        if (d != null && m != null && y != null) {
          if (y < 100) y += 2000;
          if (m >= 1 && m <= 12 && d >= 1 && d <= 31 && y >= 2020 && y <= 2045) {
            int score = 55;
            if (hasPositive) score += 40;
            if (hasNegative) score -= 40;

            final date = DateTime(y, m, d);
            candidates.add(ExpiryCandidate(date: date, confidence: score, rawText: match.group(0)!));
          }
        }
      }

      // 3. Continuous 6-digit format after positive keyword: e.g. VAL150726 or VAL 150726 (DDMMYY)
      if (hasPositive) {
        final continuousRegex = RegExp(r'(?:VAL|VALIDADE|VENC|EXP|VAI|VA1)[\s:\.]*(\d{2})(\d{2})(\d{2,4})');
        for (final match in continuousRegex.allMatches(valCleanedLine)) {
          final d = int.tryParse(match.group(1)!);
          final m = int.tryParse(match.group(2)!);
          var y = int.tryParse(match.group(3)!);
          if (d != null && m != null && y != null) {
            if (y < 100) y += 2000;
            if (m >= 1 && m <= 12 && d >= 1 && d <= 31 && y >= 2020 && y <= 2045) {
              final date = DateTime(y, m, d);
              candidates.add(ExpiryCandidate(date: date, confidence: 85, rawText: match.group(0)!));
            }
          }
        }
      }

      // 4. Short date pattern: MM/YY, MM/YYYY, MM YY (excluding HH:MM timestamps)
      final shortDateRegex = RegExp(r'(?:^|[^\d:])(\d{2})[\/\.\-\s\\\|](\d{2,4})(?:$|[^\d:])');
      for (final match in shortDateRegex.allMatches(valCleanedLine)) {
        final m = int.tryParse(match.group(1)!);
        var y = int.tryParse(match.group(2)!);
        if (m != null && y != null) {
          if (y < 100) y += 2000;
          if (m >= 1 && m <= 12 && y >= 2020 && y <= 2045) {
            final rawMatched = match.group(0)!;
            final isSpaceOnly = !rawMatched.contains('/') && !rawMatched.contains('.') && !rawMatched.contains('-') && !rawMatched.contains('|') && !rawMatched.contains('\\');

            // Only treat space-separated two numbers as MM YY if there's a positive keyword (avoids random numbers like L09 15 04)
            if (isSpaceOnly && !hasPositive) {
              continue;
            }

            int score = 35;
            if (hasPositive) score += 40;
            if (hasNegative) score -= 40;

            // Resolve MM/YY to last day of month
            final nextMonth = m == 12 ? DateTime(y + 1, 1, 1) : DateTime(y, m + 1, 1);
            final date = nextMonth.subtract(const Duration(days: 1));
            candidates.add(ExpiryCandidate(date: date, confidence: score, rawText: rawMatched));
          }
        }
      }
    }

    if (candidates.isEmpty) {
      return ExpiryParseResult();
    }

    // Sort by confidence descending, then by latest plausible date
    candidates.sort((a, b) {
      final confDiff = b.confidence.compareTo(a.confidence);
      if (confDiff != 0) return confDiff;
      return b.date.compareTo(a.date);
    });

    final top = candidates.first;
    return ExpiryParseResult(
      date: top.date,
      hasHighConfidence: top.confidence >= 70,
      candidates: candidates,
    );
  }
}
