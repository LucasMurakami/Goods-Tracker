import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:dispensa_livre/features/receipt_import/data/nfe_document_parser.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt_item_draft.dart';

const _lmMarketDanfeText = '''
RECEBEMOS DE LM MARKET COMERCIO DE PRODUTOS ALIMENTICIOS LTDA OS PRODUTOS E OU SERVIÇOS CONSTANTES DA NOTA FISCAL ELETRÔNICA
EMISSÃO 04/12/2026
CHAVE DE ACESSO
35261236841258000168550010000308991153169310
DADOS DOS PRODUTOS / SERVIÇOS
CÓD PROD DESCRIÇÃO DOS PRODUTOS / SERVIÇOS NCM / SH CST CFOP UNID QUANT. VALOR UNITÁRIO VALOR TOTAL
74328-0 KIT ARROZ MOTIGOME 10063021 1102 6108 UN 1 1,000 35,30 35,30 0,00 0,00 0,00
36243-6 LKK OYSTER SAUCE KUN 1102
CHUN 480g 17OZ
21039091 6108 UN 1 1,000 28,40 28,40 0,00 0,00 0,00
10099-1 MAEJIMA TOROROKOMBU 1102
13g
21039021 6108 UN 1 4,000 11,70 46,80 0,00 0,00 0,00
16631-7 MARUITI NORI ITIBAN 190g 12122100 0102 6108 UN 1 1,000 23,10 23,10 0,00 0,00 0,00
44931-1 NAG FURIKAKE OTONA 1102
BENISAKE 8.4g
21039021 6108 UN 1 2,000 19,40 38,80 0,00 0,00 0,00
78103-9 NAG OCHAZUKE 6P AJIWAI 1102
27g
21041011 6108 UN 1 1,000 29,70 29,70 0,00 0,00 0,00
79057-4 SeB MENTAIKO PASTE 40g 21039021 2102 6108 UN 1 1,000 17,60 17,60 0,00 0,00 0,00
79055-0 SeB YUZU MISO PASTE 40g 21039021 2102 6108 UN 1 1,000 17,60 17,60 0,00 0,00 0,00
42135-5 SIMANOCA TSUKUDANI 1102
EIYOUNI 85g
20059900 6108 UN 1 1,000 24,00 24,00 0,00 0,00 0,00
66838-5 SIMANOCA TSUKUDANI 1102
SHIJIMI SHOGA KOMBU 70g
20059900 6108 UN 1 1,000 24,00 24,00 0,00 0,00 0,00
67102-6 SIMANOCA TSUKUDANI 1102
SHISO KOMBU 90g
20059900 6108 UN 1 2,000 24,00 48,00 0,00 0,00 0,00
42137-9 SIMANOCA TSUKUDANI 1102
SHITAKE KOMBU 85g
20059900 6108 UN 1 2,000 24,00 48,00 0,00 0,00 0,00
ENDEREÇO DE ENTREGA
Avenida Obedy Cândido Vieira, 620
''';

const _sampleNfeXml = '''<?xml version="1.0" encoding="UTF-8"?>
<nfeProc versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe">
  <NFe>
    <infNFe Id="NFe35261236841258000168550010000308991153169310" versao="4.00">
      <ide>
        <dhEmi>2026-12-04T08:50:42-03:00</dhEmi>
      </ide>
      <emit>
        <xNome>LM MARKET COMERCIO DE PRODUTOS ALIMENTICIOS LTDA</xNome>
      </emit>
      <det nItem="1">
        <prod>
          <cProd>74328-0</cProd>
          <cEAN>7891000100103</cEAN>
          <xProd>KIT ARROZ MOTIGOME</xProd>
          <NCM>10063021</NCM>
          <uCom>UN</uCom>
          <qCom>1.0000</qCom>
          <vUnCom>35.30</vUnCom>
          <vProd>35.30</vProd>
        </prod>
      </det>
      <det nItem="2">
        <prod>
          <cProd>42137-9</cProd>
          <cEAN>SEM GTIN</cEAN>
          <xProd>SIMANOCA TSUKUDANI EIYOUNI 85g</xProd>
          <NCM>20059900</NCM>
          <uCom>UN</uCom>
          <qCom>2.0000</qCom>
          <vUnCom>24.00</vUnCom>
          <vProd>48.00</vProd>
        </prod>
      </det>
    </infNFe>
  </NFe>
</nfeProc>''';

void main() {
  test('parses multi-line DANFE PDF text and categorizes imported items via NCM', () {
    final receipt = NfeDocumentParser.parseDanfeText(_lmMarketDanfeText);

    expect(receipt.accessKey, '35261236841258000168550010000308991153169310');
    expect(receipt.storeName, 'LM MARKET COMERCIO DE PRODUTOS ALIMENTICIOS LTDA');
    expect(receipt.issuedAt, DateTime(2026, 12, 4));
    expect(receipt.lines.length, 12);

    final first = receipt.lines.first;
    expect(first.code, '74328-0');
    expect(first.description, 'KIT ARROZ MOTIGOME');
    expect(first.ncm, '10063021');
    expect(first.quantity, 1.0);
    expect(first.unitPriceCents, 3530);

    final oyster = receipt.lines[1];
    expect(oyster.description, 'LKK OYSTER SAUCE KUN CHUN 480g 17OZ');
    expect(oyster.ncm, '21039091');
    expect(oyster.unitPriceCents, 2840);

    final maejima = receipt.lines[2];
    expect(maejima.quantity, 4.0);
    expect(maejima.totalCents, 4680);

    final drafts = receipt.lines.map(ReceiptItemDraft.fromLine).toList();
    expect(drafts[0].categoryKey, 'grains'); // Arroz Motigome (10063021)
    expect(drafts[1].categoryKey, 'condiments'); // Oyster sauce (21039091)
    expect(drafts[4].categoryKey, 'condiments'); // Furikake (21039021)
    expect(drafts[5].categoryKey, 'condiments'); // Ochazuke (21041011)
    expect(drafts[8].categoryKey, 'canned'); // Tsukudani (20059900)
    expect(drafts[11].quantity, 2);
  });

  test('parses NF-e XML with GTIN and NCM', () {
    final receipt = NfeDocumentParser.parseNfeXml(_sampleNfeXml);

    expect(receipt.accessKey, '35261236841258000168550010000308991153169310');
    expect(receipt.storeName, 'LM MARKET COMERCIO DE PRODUTOS ALIMENTICIOS LTDA');
    expect(receipt.lines.length, 2);
    expect(receipt.lines[0].code, '7891000100103');
    expect(receipt.lines[0].gtin, '7891000100103');
    expect(receipt.lines[1].code, '42137-9');
    expect(receipt.lines[1].ncm, '20059900');

    final drafts = receipt.lines.map(ReceiptItemDraft.fromLine).toList();
    expect(drafts[0].categoryKey, 'grains');
    expect(drafts[1].categoryKey, 'canned');
    expect(drafts[1].quantity, 2);
  });

  test('parses visual-row DANFE layout where wrapped lines appear below fiscal row', () {
    const visualDanfe = '''
RECEBEMOS DE LM MARKET COMERCIO DE PRODUTOS ALIMENTICIOS LTDA OS PRODUTOS
DADOS DOS PRODUTOS / SERVIÇOS
74328-0 KIT ARROZ MOTIGOME 10063021 1102 6108 UN 1 1,000 35,30 35,30
36243-6 LKK OYSTER SAUCE KUN 21039091 1102 6108 UN 1 1,000 28,40 28,40
CHUN 480g 17OZ
10099-1 MAEJIMA TOROROKOMBU 21039021 1102 6108 UN 1 4,000 11,70 46,80
13g
ENDEREÇO DE ENTREGA
''';
    final receipt = NfeDocumentParser.parseDanfeText(visualDanfe);
    expect(receipt.lines.length, 3);
    expect(receipt.lines[1].description, 'LKK OYSTER SAUCE KUN CHUN 480g 17OZ');
    expect(receipt.lines[2].description, 'MAEJIMA TOROROKOMBU 13g');
    expect(receipt.lines[2].quantity, 4.0);
  });

  test('parses real Syncfusion-generated DANFE PDF bytes via extractTextLines()', () async {
    final doc = PdfDocument();
    final page = doc.pages.add();
    final font = PdfStandardFont(PdfFontFamily.helvetica, 9);
    page.graphics.drawString(
      'DADOS DOS PRODUTOS / SERVIÇOS',
      font,
      bounds: const Rect.fromLTWH(20, 20, 400, 14),
    );
    // Row 1: columns positioned horizontally at y = 40
    page.graphics.drawString('74328-0', font, bounds: const Rect.fromLTWH(20, 40, 50, 14));
    page.graphics.drawString('KIT ARROZ MOTIGOME', font, bounds: const Rect.fromLTWH(75, 40, 150, 14));
    page.graphics.drawString('10063021', font, bounds: const Rect.fromLTWH(230, 40, 55, 14));
    page.graphics.drawString('1102', font, bounds: const Rect.fromLTWH(290, 40, 30, 14));
    page.graphics.drawString('6108', font, bounds: const Rect.fromLTWH(325, 40, 30, 14));
    page.graphics.drawString('UN 1', font, bounds: const Rect.fromLTWH(360, 40, 30, 14));
    page.graphics.drawString('1,000', font, bounds: const Rect.fromLTWH(395, 40, 35, 14));
    page.graphics.drawString('35,30', font, bounds: const Rect.fromLTWH(435, 40, 35, 14));
    page.graphics.drawString('35,30', font, bounds: const Rect.fromLTWH(475, 40, 35, 14));

    final bytes = Uint8List.fromList(await doc.save());
    doc.dispose();

    final receipt = NfeDocumentParser.parseDanfePdfBytes(bytes);
    expect(receipt.lines.length, 1);
    expect(receipt.lines.first.code, '74328-0');
    expect(receipt.lines.first.description, 'KIT ARROZ MOTIGOME');
    expect(receipt.lines.first.ncm, '10063021');
    expect(receipt.lines.first.unitPriceCents, 3530);
  });
}
