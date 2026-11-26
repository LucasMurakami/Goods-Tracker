import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/scanner/barcode/gs1_parser.dart';

void main() {
  group('Gs1Parser', () {
    test('parses plain EAN-13 barcode', () {
      final res = Gs1Parser.parse('7891000315507');
      expect(res.gtin, '7891000315507');
      expect(res.expirationDate, isNull);
    });

    test('parses GS1 parenthesized format with expiry AI(17)', () {
      final res = Gs1Parser.parse('(01)07891000315507(17)261231');
      expect(res.gtin, '07891000315507');
      expect(res.expirationDate, DateTime(2026, 12, 31));
    });

    test('parses GS1 digital link URL with expiry AI(17)', () {
      final res = Gs1Parser.parse('https://id.gs1.org/01/07891000315507/17/261015/10/LOT123');
      expect(res.gtin, '07891000315507');
      expect(res.expirationDate, DateTime(2026, 10, 15));
    });

    test('parses GS1 date with day 00 as end of month', () {
      final res = Gs1Parser.parse('(01)07891000315507(17)260200');
      // Feb 2026 has 28 days
      expect(res.expirationDate, DateTime(2026, 2, 28));
    });
  });
}
