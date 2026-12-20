import 'dart:convert';
import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';

/// Universal parser for Brazilian NF-e (modelo 55) documents:
/// - NF-e XML (`<nfeProc>` / `<NFe>`)
/// - DANFE PDF (digital text PDFs from any ERP, anchored on `NCM + CFOP`).
class NfeDocumentParser {
  NfeDocumentParser._();

  static Receipt parseFile({required Uint8List bytes, required String fileName}) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.xml')) {
      return parseNfeXml(utf8.decode(bytes, allowMalformed: true));
    }
    // Sniff XML even if extension is missing.
    final head = utf8.decode(bytes.take(64).toList(), allowMalformed: true).trimLeft();
    if (head.startsWith('<')) {
      return parseNfeXml(utf8.decode(bytes, allowMalformed: true));
    }
    return parseDanfePdfBytes(bytes);
  }

  static Receipt parseNfeXml(String xmlText) {
    final doc = XmlDocument.parse(xmlText);
    final infNFe = doc.findAllElements('infNFe').firstOrNull;
    String? accessKey = infNFe?.getAttribute('Id')?.replaceFirst(RegExp(r'^NFe', caseSensitive: false), '');
    accessKey ??= doc.findAllElements('chNFe').firstOrNull?.innerText.trim();

    final emit = doc.findAllElements('emit').firstOrNull;
    final storeName = _nonEmpty(emit?.findElements('xFant').firstOrNull?.innerText) ??
        _nonEmpty(emit?.findElements('xNome').firstOrNull?.innerText);

    final ide = doc.findAllElements('ide').firstOrNull;
    final rawDate = _nonEmpty(ide?.findElements('dhEmi').firstOrNull?.innerText) ??
        _nonEmpty(ide?.findElements('dEmi').firstOrNull?.innerText);
    final issuedAt = rawDate != null ? DateTime.tryParse(rawDate) : null;

    final lines = <ReceiptLine>[];
    for (final det in doc.findAllElements('det')) {
      final prod = det.findElements('prod').firstOrNull;
      if (prod == null) continue;

      final description = _nonEmpty(prod.findElements('xProd').firstOrNull?.innerText);
      if (description == null) continue;

      final cEan = _nonEmpty(prod.findElements('cEAN').firstOrNull?.innerText);
      final cProd = _nonEmpty(prod.findElements('cProd').firstOrNull?.innerText);
      final code = (cEan != null && cEan.toUpperCase() != 'SEM GTIN' && ReceiptLine.isValidGtin(cEan))
          ? cEan
          : cProd;

      final ncm = _nonEmpty(prod.findElements('NCM').firstOrNull?.innerText);
      final unit = _normalizeUnit(_nonEmpty(prod.findElements('uCom').firstOrNull?.innerText) ?? 'UN');
      final quantity = _parseDecimal(prod.findElements('qCom').firstOrNull?.innerText) ?? 1.0;
      final unitPriceCents = _parseMoneyCents(prod.findElements('vUnCom').firstOrNull?.innerText);
      final totalCents = _parseMoneyCents(prod.findElements('vProd').firstOrNull?.innerText);

      lines.add(
        ReceiptLine(
          description: description,
          code: code,
          ncm: ncm,
          quantity: quantity,
          unit: unit,
          unitPriceCents: unitPriceCents,
          totalCents: totalCents,
        ),
      );
    }

    return Receipt(
      accessKey: accessKey,
      storeName: storeName,
      issuedAt: issuedAt,
      lines: lines,
    );
  }

  static Receipt parseDanfePdfBytes(Uint8List bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      final textLines = extractor.extractTextLines();
      if (textLines.isNotEmpty) {
        final visualText = _reconstructVisualRows(textLines);
        final visualReceipt = parseDanfeText(visualText);
        if (visualReceipt.lines.isNotEmpty) {
          return visualReceipt;
        }
      }
      final rawText = extractor.extractText();
      return parseDanfeText(rawText);
    } finally {
      document.dispose();
    }
  }

  /// Groups Syncfusion [TextLine]s by page and vertical row (`bounds.top`),
  /// sorting tokens left-to-right so table columns stay on the same line.
  static String _reconstructVisualRows(List<TextLine> textLines) {
    final byPage = <int, List<TextLine>>{};
    for (final tl in textLines) {
      if (tl.text.trim().isEmpty) continue;
      byPage.putIfAbsent(tl.pageIndex, () => []).add(tl);
    }

    final pageIndices = byPage.keys.toList()..sort();
    final out = StringBuffer();
    for (final page in pageIndices) {
      final items = byPage[page]!
        ..sort((a, b) {
          final dy = a.bounds.top.compareTo(b.bounds.top);
          return dy != 0 ? dy : a.bounds.left.compareTo(b.bounds.left);
        });

      final rows = <List<TextLine>>[];
      for (final item in items) {
        if (rows.isEmpty || (item.bounds.top - rows.last.first.bounds.top).abs() > 4.5) {
          rows.add([item]);
        } else {
          rows.last.add(item);
        }
      }

      for (final row in rows) {
        row.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
        out.writeln(row.map((e) => e.text.trim()).join(' '));
      }
    }
    return out.toString();
  }

  // Anchors on NCM (8 digits) + optional CST (3-4 digits) + CFOP (4 digits starting 1/2/5/6/7)
  // + unit + quantity + unit price + total price.
  static final _fiscalAnchor = RegExp(
    r'(\d{8})\s+(?:(\d{3,4})\s+)?([12567]\d{3})\s+([A-Za-z]{1,6}(?:\s+\d{1,3})?)\s+(\d+(?:\.\d{3})*(?:,\d+)?)\s+(\d+(?:\.\d{3})*,\d{2,4})\s+(\d+(?:\.\d{3})*,\d{2})',
  );

  // Some ERPs (e.g. CeltaWare) emit table columns right-to-left in the PDF stream:
  // V.TOTAL + V.UNIT + QUANT + UNID + CFOP + NCM
  // or (when UNID sorts right of NCM): V.TOTAL + V.UNIT + QUANT + CFOP + NCM + [0,00] + UNID
  static final _reverseFiscalAnchor = RegExp(
    r'(\d+(?:\.\d{3})*,\d{2})\s+(\d+(?:\.\d{3})*,\d{2,4})\s+(\d+(?:\.\d{3})*(?:,\d+)?)\s+(?:([A-Za-z]{1,6}(?:\s+\d{1,3})?)\s+([12567]\d{3})\s+(\d{8})|([12567]\d{3})\s+(\d{8})\s+(?:\d+(?:\.\d{3})*,\d{2}\s+)?([A-Za-z]{1,6}(?:\s+\d{1,3})?))',
  );

  // Variant where CFOP + NCM + UNID + ICMS(0,00 0,00) precede V.TOTAL + V.UNIT + QUANT
  static final _splitReverseFiscalAnchor = RegExp(
    r'([12567]\d{3})\s+(\d{8})\s+(?:\d+(?:\.\d{3})*,\d{2}\s+)?([A-Za-z]{1,6}(?:\s+\d{1,3})?)\s+(?:\d+(?:\.\d{3})*,\d{2}\s+)+(\d+(?:\.\d{3})*,\d{2})\s+(\d+(?:\.\d{3})*,\d{2,4})\s+(\d+(?:\.\d{3})*(?:,\d+)?)',
  );

  static final _leadingCode = RegExp(r'^([A-Za-z0-9._-]{2,20})\s+(.+)$');
  static final _strayTrailingCst = RegExp(r'\s+\d{3,4}$');
  static final _accessKeyRe = RegExp(r'(?:\d[\s.-]*){44}');
  static final _dateRe = RegExp(r'\b(\d{2})/(\d{2})/(\d{4})\b');

  static Receipt parseDanfeText(String text) {
    final normalizedText = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    String? accessKey;
    final keyMatch = _accessKeyRe.firstMatch(normalizedText);
    if (keyMatch != null) {
      final digits = keyMatch.group(0)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 44) accessKey = digits;
    }

    String? storeName;
    final recebemosMatch = RegExp(
      r'RECEBEMOS\s+DE\s+(.+?)\s+OS\s+PRODUTOS',
      caseSensitive: false,
    ).firstMatch(normalizedText);
    if (recebemosMatch != null) {
      storeName = _nonEmpty(recebemosMatch.group(1)?.replaceAll(RegExp(r'\s+'), ' '));
    }

    DateTime? issuedAt;
    final dateMatch = _dateRe.firstMatch(normalizedText);
    if (dateMatch != null) {
      final d = int.tryParse(dateMatch.group(1)!);
      final m = int.tryParse(dateMatch.group(2)!);
      final y = int.tryParse(dateMatch.group(3)!);
      if (d != null && m != null && y != null) {
        issuedAt = DateTime(y, m, d);
      }
    }

    final rawLines = normalizedText.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final hasProductsHeader = rawLines.any(
      (l) => l.toUpperCase().contains('DADOS DOS PRODUTOS'),
    );

    bool inProductsSection = !hasProductsHeader;
    final pending = <String>[];
    final lines = <ReceiptLine>[];

    for (final rawLine in rawLines) {
      final upper = rawLine.toUpperCase();

      if (upper.contains('DADOS DOS PRODUTOS')) {
        inProductsSection = true;
        pending.clear();
        continue;
      }

      if (hasProductsHeader &&
          (upper.contains('ENDEREÇO DE ENTREGA') ||
              upper.contains('ENDERECO DE ENTREGA') ||
              upper.contains('ENDEREÇO DE COBRANÇA') ||
              upper.contains('CÁLCULO DO ISSQN') ||
              upper.contains('CALCULO DO ISSQN') ||
              upper.contains('DADOS ADICIONAIS'))) {
        inProductsSection = false;
        pending.clear();
        continue;
      }

      if (!inProductsSection) continue;
      if (_isTableHeaderLine(upper)) continue;

      final forwardMatch = _fiscalAnchor.firstMatch(rawLine);
      final reverseMatch = forwardMatch == null ? _reverseFiscalAnchor.firstMatch(rawLine) : null;
      final splitReverseMatch =
          (forwardMatch == null && reverseMatch == null) ? _splitReverseFiscalAnchor.firstMatch(rawLine) : null;
      final match = forwardMatch ?? reverseMatch ?? splitReverseMatch;
      if (match == null) {
        // In visual-row DANFE PDFs, wrapped description lines (e.g. "CHUN 480g 17OZ")
        // appear on the row *below* the fiscal anchor row of that product.
        if (pending.isEmpty &&
            lines.isNotEmpty &&
            !_startsWithProductCode(rawLine) &&
            !RegExp(r'\d+,\d{2}').hasMatch(rawLine)) {
          final prev = lines.last;
          lines[lines.length - 1] = ReceiptLine(
            description: '${prev.description} $rawLine'.replaceAll(RegExp(r'\s+'), ' ').trim(),
            code: prev.code,
            ncm: prev.ncm,
            quantity: prev.quantity,
            unit: prev.unit,
            unitPriceCents: prev.unitPriceCents,
            totalCents: prev.totalCents,
          );
        } else {
          pending.add(rawLine);
        }
        continue;
      }

      var prefixOnLine = rawLine.substring(0, match.start).trim();
      // In reverse-column PDFs, B.CALC ICMS / V.ICMS ("0,00 0,00") sit just before V.TOTAL.
      if (reverseMatch != null) {
        prefixOnLine = prefixOnLine.replaceAll(RegExp(r'(?:\s+\d+(?:\.\d{3})*,\d{2})+\s*$'), '').trim();
      }
      final combinedParts = [...pending, if (prefixOnLine.isNotEmpty) prefixOnLine];
      pending.clear();

      var combinedDesc = combinedParts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      combinedDesc = combinedDesc.replaceFirst(_strayTrailingCst, '').trim();
      // Strip leading 4-digit CST (e.g. 1102 / 0102 / 2102) when it precedes the product code.
      combinedDesc = combinedDesc.replaceFirst(RegExp(r'^(?:0\d{3}|1\d{3}|2\d{3})\s+'), '').trim();

      String? code;
      final codeMatch = _leadingCode.firstMatch(combinedDesc);
      if (codeMatch != null && RegExp(r'\d').hasMatch(codeMatch.group(1)!)) {
        code = codeMatch.group(1);
        combinedDesc = codeMatch.group(2)!.trim();
      }
      // Clean any stray CST token that sat right between wrapped lines.
      combinedDesc = combinedDesc.replaceAll(RegExp(r'\s+(?:1102|0102|2102|0000)\s+'), ' ').trim();

      if (combinedDesc.isEmpty) continue;

      final String ncm;
      final String unit;
      final double quantity;
      final int? unitPriceCents;
      final int? totalCents;
      if (forwardMatch != null) {
        ncm = forwardMatch.group(1)!;
        unit = _normalizeUnit(forwardMatch.group(4)!);
        quantity = _parseDecimal(forwardMatch.group(5)!) ?? 1.0;
        unitPriceCents = _parseMoneyCents(forwardMatch.group(6)!);
        totalCents = _parseMoneyCents(forwardMatch.group(7)!);
      } else if (reverseMatch != null) {
        totalCents = _parseMoneyCents(reverseMatch.group(1)!);
        unitPriceCents = _parseMoneyCents(reverseMatch.group(2)!);
        quantity = _parseDecimal(reverseMatch.group(3)!) ?? 1.0;
        unit = _normalizeUnit(reverseMatch.group(4) ?? reverseMatch.group(9)!);
        ncm = reverseMatch.group(6) ?? reverseMatch.group(8)!;
      } else {
        ncm = splitReverseMatch!.group(2)!;
        unit = _normalizeUnit(splitReverseMatch.group(3)!);
        totalCents = _parseMoneyCents(splitReverseMatch.group(4)!);
        unitPriceCents = _parseMoneyCents(splitReverseMatch.group(5)!);
        quantity = _parseDecimal(splitReverseMatch.group(6)!) ?? 1.0;
      }

      lines.add(
        ReceiptLine(
          description: combinedDesc,
          code: code,
          ncm: ncm,
          quantity: quantity,
          unit: unit,
          unitPriceCents: unitPriceCents,
          totalCents: totalCents,
        ),
      );
    }

    return Receipt(
      accessKey: accessKey,
      storeName: storeName,
      issuedAt: issuedAt,
      lines: lines,
    );
  }

  static bool _startsWithProductCode(String line) {
    final m = _leadingCode.firstMatch(line);
    return m != null && RegExp(r'\d').hasMatch(m.group(1)!);
  }

  static bool _isTableHeaderLine(String upper) {
    const tokens = [
      'CÓD',
      'COD',
      'PROD',
      'DESCRIÇÃO DOS',
      'DESCRICAO DOS',
      'PRODUTOS / SERVIÇOS',
      'PRODUTOS / SERVICOS',
      'NCM /',
      'SH',
      'CST',
      'CFOP',
      'UNID',
      'QUANT.',
      'VALOR',
      'UNITÁRIO',
      'UNITARIO',
      'TOTAL',
      'B.CALC.',
      'VALO',
      'R I.C.M',
      'R I.P.I',
      'R DES',
      'ICMS',
      'IPI',
      'ALIQ.',
    ];
    if (tokens.contains(upper)) return true;
    return (upper.contains('DESCRIÇÃO DOS') && upper.contains('CFOP')) ||
        (upper.contains('PRODUTOS / SERVIÇOS') && upper.contains('UNITÁRIO')) ||
        upper.startsWith('CÓD') && upper.contains('PROD') ||
        upper.startsWith('NCM /') ||
        upper.startsWith('CST ') ||
        upper.startsWith('VALO ') ||
        upper.startsWith('R I.');
  }

  static String _normalizeUnit(String raw) {
    final first = raw.trim().split(RegExp(r'\s+')).first.toUpperCase();
    return first.isEmpty ? 'UN' : first;
  }

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static double? _parseDecimal(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(s);
  }

  static int? _parseMoneyCents(String? raw) {
    final d = _parseDecimal(raw);
    return d == null ? null : (d * 100).round();
  }
}
