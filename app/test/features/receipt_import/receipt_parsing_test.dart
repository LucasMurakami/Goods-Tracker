import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/receipt_import/data/nfce_page_parser.dart';
import 'package:dispensa_livre/features/receipt_import/data/receipt_fetcher.dart';
import 'package:dispensa_livre/features/receipt_import/domain/nfce_qr_code.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt_item_draft.dart';

const spKey = '35261212345678000190650010001234561123456786';
const mgKey = '31261298765432000110650020000007891876543218';

/// The national SEFAZ layout (SP, RS, PR, BA…), trimmed to what matters.
const nationalPage = '''
<html><head><meta charset="utf-8"></head><body>
<div id="conteudo">
  <div class="txtCenter">
    <div id="u20" class="txtTopo">SUPERMERCADO BOM PRE&Ccedil;O LTDA</div>
    <div class="text">CNPJ: 12.345.678/0001-90</div>
  </div>
  <table id="tabResult" cellspacing="0" cellpadding="0" border="0" align="center">
    <tr id="Item + 1">
      <td valign="top"><span class="txtTit2">LEITE UHT INTEGRAL ITALAC 1L</span>
        <span class="RCod">(C&oacute;digo: 7898080640000 )</span><br>
        <span class="Rqtd"><strong>Qtde.:</strong>2</span>
        <span class="RUN"><strong>UN: </strong>UN</span>
        <span class="RvlUnit"><strong>Vl. Unit.:</strong>&nbsp;5,49</span></td>
      <td align="right" valign="top" class="txtTit noWrap">Vl. Total<br><span class="valor">10,98</span></td>
    </tr>
    <tr id="Item + 2">
      <td valign="top"><span class="txtTit2">BANANA PRATA KG</span>
        <span class="RCod">(C&oacute;digo: 2001 )</span><br>
        <span class="Rqtd"><strong>Qtde.:</strong>0,532</span>
        <span class="RUN"><strong>UN: </strong>KG</span>
        <span class="RvlUnit"><strong>Vl. Unit.:</strong>&nbsp;6,99</span></td>
      <td align="right" valign="top" class="txtTit noWrap">Vl. Total<br><span class="valor">3,72</span></td>
    </tr>
    <tr id="Item + 3">
      <td valign="top"><span class="txtTit2">ARROZ BRANCO TIPO 1 5KG</span>
        <span class="RCod">(C&oacute;digo: 7896005800010 )</span><br>
        <span class="Rqtd"><strong>Qtde.:</strong>1</span>
        <span class="RUN"><strong>UN: </strong>UN</span>
        <span class="RvlUnit"><strong>Vl. Unit.:</strong>&nbsp;1.027,90</span></td>
      <td align="right" valign="top" class="txtTit noWrap">Vl. Total<br><span class="valor">1.027,90</span></td>
    </tr>
    <tr id="Item + 4">
      <td valign="top"><span class="txtTit2">LEITE UHT INTEGRAL ITALAC 1L</span>
        <span class="RCod">(C&oacute;digo: 7898080640000 )</span><br>
        <span class="Rqtd"><strong>Qtde.:</strong>1</span>
        <span class="RUN"><strong>UN: </strong>UN</span>
        <span class="RvlUnit"><strong>Vl. Unit.:</strong>&nbsp;5,49</span></td>
      <td align="right" valign="top" class="txtTit noWrap">Vl. Total<br><span class="valor">5,49</span></td>
    </tr>
  </table>
  <div id="infos"><ul><li>
    <strong>N&uacute;mero: </strong>123456 <strong>S&eacute;rie: </strong>1
    <strong>Emiss&atilde;o: </strong>01/12/2026 18:32:10 - Via Consumidor
  </li></ul>
  <span class="chave">3526 1212 3456 7800 0190 6500 1000 1234 5611 2345 6786</span></div>
</div></body></html>
''';

/// Minas Gerais' own portal layout.
const minasPage = '''
<html><body>
<table class="table table-striped"><thead><tr><th class="text-center"><h4><b>PADARIA PAO QUENTE ME</b></h4></th></tr></thead></table>
<table class="table table-striped">
  <tr>
    <td><h7>PAO FRANCES</h7>(C&oacute;digo: 15)</td>
    <td>Qtde total de &iacute;tens: 0.4500</td>
    <td>UN: KG</td>
    <td>Valor total R\$: R\$ 7,20</td>
  </tr>
  <tr>
    <td><h7>MANTEIGA C/SAL 200G</h7>(C&oacute;digo: 7891000100103)</td>
    <td>Qtde total de &iacute;tens: 2.0000</td>
    <td>UN: UN</td>
    <td>Valor total R\$: R\$ 25,80</td>
  </tr>
</table>
<div>Data Emiss&atilde;o: 28/11/2026 09:15:00</div>
</body></html>
''';

void main() {
  group('NfceQrCode', () {
    test('reads the access key from a version 2 QR code', () {
      final qr = NfceQrCode.tryParse(
        'https://www.nfce.fazenda.sp.gov.br/NFCeConsultaPublica/Paginas/ConsultaQRCode.aspx?p=$spKey|2|1|1|ABCDEF0123',
      );
      expect(qr, isNotNull);
      expect(qr!.accessKey, spKey);
      expect(qr.stateCode, '35');
    });

    test('reads URL-encoded pipes and version 1 chNFe links', () {
      expect(
        NfceQrCode.tryParse('https://www.fazenda.pr.gov.br/nfce/qrcode?p=$spKey%7C2%7C1%7C1%7CABC')?.accessKey,
        spKey,
      );
      expect(
        NfceQrCode.tryParse('http://nfce.sefaz.pe.gov.br/nfce/consulta?chNFe=$mgKey&nVersao=100&tpAmb=1')?.accessKey,
        mgKey,
      );
    });

    test('refuses product barcodes, other sites and broken keys', () {
      expect(NfceQrCode.tryParse('7891000100103'), isNull);
      expect(NfceQrCode.tryParse('https://example.com/qrcode?p=$spKey|2|1|1|ABC'), isNull);
      expect(NfceQrCode.tryParse('https://evil.gov.br.example.com/?p=$spKey|2'), isNull);
      final wrongDigit = '${spKey.substring(0, 43)}0';
      expect(NfceQrCode.tryParse('https://www.sefaz.rs.gov.br/NFCE/NFCE-COM.aspx?p=$wrongDigit|2|1|1|X'), isNull);
    });
  });

  group('NfcePageParser', () {
    test('reads every line of the national layout', () {
      final receipt = NfcePageParser.parse(nationalPage);
      expect(receipt.storeName, 'SUPERMERCADO BOM PREÇO LTDA');
      expect(receipt.issuedAt, DateTime(2026, 12, 1, 18, 32));
      expect(receipt.accessKey, spKey);
      expect(receipt.lines, hasLength(4));

      final milk = receipt.lines.first;
      expect(milk.description, 'LEITE UHT INTEGRAL ITALAC 1L');
      expect(milk.code, '7898080640000');
      expect(milk.gtin, '7898080640000');
      expect(milk.quantity, 2);
      expect(milk.unit, 'UN');
      expect(milk.unitPriceCents, 549);
      expect(milk.totalCents, 1098);

      final banana = receipt.lines[1];
      expect(banana.quantity, closeTo(0.532, 1e-9));
      expect(banana.unit, 'KG');
      expect(banana.isMeasured, isTrue);
      expect(banana.gtin, isNull, reason: '2001 is a store code, not a barcode');

      expect(receipt.lines[2].totalCents, 102790, reason: 'thousands separator');
    });

    test('reads the Minas Gerais layout', () {
      final receipt = NfcePageParser.parse(minasPage);
      expect(receipt.storeName, 'PADARIA PAO QUENTE ME');
      expect(receipt.issuedAt, DateTime(2026, 11, 28, 9, 15));
      expect(receipt.lines, hasLength(2));
      expect(receipt.lines[0].quantity, closeTo(0.45, 1e-9));
      expect(receipt.lines[0].totalCents, 720);
      expect(receipt.lines[1].quantity, 2);
      expect(receipt.lines[1].unitPriceCents, 1290);
    });

    test('a page without products gives an empty receipt', () {
      expect(NfcePageParser.parse('<html><body>Captcha</body></html>').lines, isEmpty);
    });

    test('finds an embedded iframe', () {
      expect(
        NfcePageParser.iframeSource('<iframe id="x" src="https://dfe-portal.svrs.rs.gov.br/Dfe/QrCodeNFce?p=1&amp;a=2">'),
        'https://dfe-portal.svrs.rs.gov.br/Dfe/QrCodeNFce?p=1&a=2',
      );
    });

    test('decodes Latin-1 pages', () {
      final bytes = [0x50, 0xC3, 0x4F]; // "PÃO" in ISO-8859-1
      expect(ReceiptFetcher.decodeBody(bytes), 'PÃO');
    });
  });

  group('ReceiptItemDraft', () {
    test('turns a counted line into whole units with the unit price', () {
      final draft = ReceiptItemDraft.fromLine(const ReceiptLine(
        description: 'LEITE UHT INTEGRAL ITALAC 1L',
        code: '7898080640000',
        quantity: 2,
        unit: 'UN',
        unitPriceCents: 549,
        totalCents: 1098,
      ));
      expect(draft.name, 'Leite UHT integral italac 1 L');
      expect(draft.barcode, '7898080640000');
      expect(draft.quantity, 2);
      expect(draft.quantityLabel, '1 L');
      expect(draft.priceCents, 549);
      expect(draft.categoryKey, 'dairy');
      expect(draft.location, 'fridge');
      expect(draft.include, isTrue);
    });

    test('turns a weighed line into one item labelled with its weight', () {
      final draft = ReceiptItemDraft.fromLine(const ReceiptLine(
        description: 'BANANA PRATA KG',
        code: '2001',
        quantity: 0.532,
        unit: 'KG',
        unitPriceCents: 699,
        totalCents: 372,
      ));
      expect(draft.name, 'Banana prata');
      expect(draft.quantity, 1);
      expect(draft.quantityLabel, '0,532 kg');
      expect(draft.priceCents, 372);
      expect(draft.barcode, isNull);
      expect(draft.categoryKey, 'produce');
    });

    test('merges the same product printed on two lines', () {
      final lines = NfcePageParser.parse(nationalPage).lines;
      final merged = ReceiptItemDraft.mergeDuplicates(lines);
      expect(merged, hasLength(3));
      final milk = merged.firstWhere((l) => l.code == '7898080640000');
      expect(milk.quantity, 3);
      expect(milk.totalCents, 1647);
    });

    test('restores accents receipts leave out', () {
      expect(ReceiptNames.tidy('FEIJAO CARIOCA CAMIL 1KG'), 'Feijão carioca camil 1 kg');
      expect(ReceiptNames.tidy('PAO FRANCES'), 'Pão francês');
    });

    test('validates GTIN check digits', () {
      expect(ReceiptLine.isValidGtin('7891000100103'), isTrue);
      expect(ReceiptLine.isValidGtin('78912939'), isTrue);
      expect(ReceiptLine.isValidGtin('7891000100104'), isFalse);
      expect(ReceiptLine.isValidGtin('2001'), isFalse);
      expect(ReceiptLine.isValidGtin('0000000000000'), isFalse);
    });
  });
}
