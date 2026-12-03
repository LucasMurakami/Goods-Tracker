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

  group('productCode', () {
    test('accepts EAN-13, EAN-8 and UPC-A with a correct check digit', () {
      expect(Gs1Parser.productCode('7891000100103'), '7891000100103');
      expect(Gs1Parser.productCode('78912939'), '78912939');
      expect(Gs1Parser.productCode('036000291452'), '036000291452');
    });

    test('ignores misreads: wrong check digit, short fragments, letters', () {
      expect(Gs1Parser.productCode('7891000100104'), isNull, reason: 'one digit off');
      expect(Gs1Parser.productCode('000012'), isNull, reason: 'a fragment from another symbology');
      expect(Gs1Parser.productCode('2001'), isNull);
      expect(Gs1Parser.productCode('ABC-123'), isNull);
      expect(Gs1Parser.productCode('https://www.nfce.fazenda.sp.gov.br/qrcode?p=1'), isNull);
    });

    test('reads the GTIN and expiry from a raw GS1 DataMatrix element string', () {
      final r = Gs1Parser.parse('010789100010010310LOTE717261231');
      expect(r.gtin, '07891000100103');
      expect(r.expirationDate, DateTime(2026, 12, 31));
      expect(Gs1Parser.productCode('0107891000100103'), '07891000100103');
    });
  });
}
