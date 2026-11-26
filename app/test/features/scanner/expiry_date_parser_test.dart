import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/scanner/expiry_ocr/expiry_date_parser.dart';

void main() {
  group('ExpiryDateParser', () {
    test('extracts clear VAL date DD/MM/YY', () {
      const text = '''
      LEITE INTEGRAL
      VAL: 25/11/26
      LOTE 8891
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 11, 25));
      expect(res.hasHighConfidence, isTrue);
    });

    test('ignores FAB and picks VAL when both present', () {
      const text = '''
      FAB: 10/01/26
      VAL: 10/07/26
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 10));
      expect(res.hasHighConfidence, isTrue);
    });

    test('resolves MM/YY to last day of month', () {
      const text = 'VALIDADE 05/27';
      final res = ExpiryDateParser.parse(text);
      // May 2027 has 31 days
      expect(res.date, DateTime(2027, 5, 31));
      expect(res.hasHighConfidence, isTrue);
    });

    test('empty or text without dates returns null', () {
      const text = 'SABOR MORANGO 200G';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, isNull);
      expect(res.hasHighConfidence, isFalse);
    });

    test('extracts date with spaces as separators (dot-matrix print)', () {
      const text = '''
      VAL 15 07 26
      L05 22:01
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 15));
      expect(res.hasHighConfidence, isTrue);
    });

    test('recovers from OCR noise like O instead of 0 and I instead of 1', () {
      const text = '''
      VAL I5/O7/26
      LOTE 332
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 15));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses month name abbreviation like 15 JUL 26', () {
      const text = 'VAL 15 JUL 26';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 15));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses continuous 6 digits after VAL keyword', () {
      const text = 'VAL150726';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 15));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses bottle stamp VAL 07/26 with L09 15:04 timestamp below it', () {
      const text = '''
      VAL 07/26
      L09 15:04
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 31));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses bottle stamp with space VAL 07 26', () {
      const text = '''
      VAL 07 26
      L09 15:04
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 31));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses bottle stamp where VAL is misread as VAI or VA1', () {
      const text = '''
      VAI 07/26
      L09 15:04
      ''';
      final res = ExpiryDateParser.parse(text);
      expect(res.date, DateTime(2026, 7, 31));
      expect(res.hasHighConfidence, isTrue);
    });

    test('parses spaced V A L dot matrix and V: abbreviation', () {
      const text1 = '''
      V A L 07/26
      L09 15:04
      ''';
      expect(ExpiryDateParser.parse(text1).date, DateTime(2026, 7, 31));

      const text2 = 'V: 07/26';
      expect(ExpiryDateParser.parse(text2).date, DateTime(2026, 7, 31));

      const text3 = 'VAL 07|26';
      expect(ExpiryDateParser.parse(text3).date, DateTime(2026, 7, 31));

      const text4 = 'VAL 07/2026';
      expect(ExpiryDateParser.parse(text4).date, DateTime(2026, 7, 31));
    });
  });
}
