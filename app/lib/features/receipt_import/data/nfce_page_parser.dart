import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';

/// Reads the purchase out of a SEFAZ "consulta NFC-e" HTML page.
///
/// Every state renders the same data with slightly different markup, so the
/// parser works on the visible text of each table row rather than on tags.
/// Two layouts are understood:
///
/// * the national one (SP, RS/SVRS, PR, BA, RJ and most states):
///   `ARROZ TIPO 1 (Código: 789…) Qtde.:2 UN: UN Vl. Unit.: 5,49 Vl. Total 10,98`
/// * Minas Gerais:
///   `ARROZ TIPO 1 (Código: 789…) Qtde total de ítens: 2.0000 UN: UN Valor total R$: R$ 10,98`
class NfcePageParser {
  NfcePageParser._();

  static final _national = RegExp(
    r'^(?<desc>.+?)\s*\(\s*C[óo]digo\s*:\s*(?<code>[^)]*?)\s*\)\s*'
    r'Qtde\.?\s*:\s*(?<qty>[\d.,]+)\s*'
    r'UN\s*:\s*(?<unit>[A-Za-z0-9]+)\s*'
    r'Vl\.?\s*Unit\.?\s*:\s*(?<unitPrice>[\d.,]+)\s*'
    r'Vl\.?\s*Total\s*:?\s*(?<total>[\d.,]+)',
    caseSensitive: false,
  );

  static final _minas = RegExp(
    r'^(?<desc>.+?)\s*\(\s*C[óo]digo\s*:\s*(?<code>[^)]*?)\s*\)\s*'
    r'Qtde\.?\s*total\s*de\s*[íi]tens\s*:\s*(?<qty>[\d.,]+)\s*'
    r'UN\s*:\s*(?<unit>[A-Za-z0-9]+)\s*'
    r'Valor\s*total\s*R\$\s*:\s*(?:R\$)?\s*(?<total>[\d.,]+)',
    caseSensitive: false,
  );

  static Receipt parse(String html) {
    final lines = <ReceiptLine>[];
    for (final rowHtml in _rows(html)) {
      final text = htmlToText(rowHtml);
      final line = _parseNational(text) ?? _parseMinas(text);
      if (line != null) lines.add(line);
    }
    return Receipt(
      accessKey: _accessKey(html),
      storeName: _storeName(html),
      issuedAt: _issuedAt(html),
      lines: lines,
    );
  }

  /// The address of an embedded page (some states wrap the receipt in an
  /// iframe), so the fetcher can follow it once.
  static String? iframeSource(String html) {
    final m = RegExp(r'''<iframe[^>]*\ssrc\s*=\s*["']([^"']+)["']''', caseSensitive: false).firstMatch(html);
    return m == null ? null : decodeEntities(m.group(1)!);
  }

  static Iterable<String> _rows(String html) sync* {
    final rowStart = RegExp(r'<tr[\s>]', caseSensitive: false);
    final starts = rowStart.allMatches(html).map((m) => m.start).toList();
    for (var i = 0; i < starts.length; i++) {
      final end = i + 1 < starts.length ? starts[i + 1] : html.length;
      yield html.substring(starts[i], end);
    }
  }

  static ReceiptLine? _parseNational(String text) {
    final m = _national.firstMatch(text);
    if (m == null) return null;
    final qty = parseQuantity(m.namedGroup('qty')!);
    if (qty == null || qty <= 0) return null;
    return ReceiptLine(
      description: m.namedGroup('desc')!.trim(),
      code: _blankToNull(m.namedGroup('code')),
      quantity: qty,
      unit: m.namedGroup('unit')!.toUpperCase(),
      unitPriceCents: parseMoneyCents(m.namedGroup('unitPrice')!),
      totalCents: parseMoneyCents(m.namedGroup('total')!),
    );
  }

  static ReceiptLine? _parseMinas(String text) {
    final m = _minas.firstMatch(text);
    if (m == null) return null;
    final qty = parseQuantity(m.namedGroup('qty')!);
    if (qty == null || qty <= 0) return null;
    final total = parseMoneyCents(m.namedGroup('total')!);
    return ReceiptLine(
      description: m.namedGroup('desc')!.trim(),
      code: _blankToNull(m.namedGroup('code')),
      quantity: qty,
      unit: m.namedGroup('unit')!.toUpperCase(),
      unitPriceCents: total == null ? null : (total / qty).round(),
      totalCents: total,
    );
  }

  static String? _blankToNull(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static String? _accessKey(String html) {
    final m = RegExp(r'class\s*=\s*"chave"[^>]*>([\d\s]+)<', caseSensitive: false).firstMatch(html);
    if (m != null) {
      final digits = m.group(1)!.replaceAll(RegExp(r'\s'), '');
      if (digits.length == 44) return digits;
    }
    final text = htmlToText(html);
    final spaced = RegExp(r'(\d{4}(?:\s\d{4}){10})').firstMatch(text);
    return spaced?.group(1)!.replaceAll(' ', '');
  }

  static String? _storeName(String html) {
    for (final pattern in [
      RegExp(r'id\s*=\s*"u20"[^>]*>(.*?)</', caseSensitive: false, dotAll: true),
      RegExp(r'class\s*=\s*"txtTopo"[^>]*>(.*?)</', caseSensitive: false, dotAll: true),
      RegExp(r'<th[^>]*>\s*<h4>\s*<b>(.*?)</b>', caseSensitive: false, dotAll: true),
    ]) {
      final m = pattern.firstMatch(html);
      if (m != null) {
        final name = htmlToText(m.group(1)!);
        if (name.isNotEmpty) return name;
      }
    }
    return null;
  }

  static DateTime? _issuedAt(String html) {
    final text = htmlToText(html);
    final m = RegExp(r'Emiss[ãa]o\s*:?\s*(\d{2})/(\d{2})/(\d{4})(?:\s+(\d{2}):(\d{2}))?', caseSensitive: false)
            .firstMatch(text) ??
        RegExp(r'Data\s*(?:de\s*)?Emiss[ãa]o\s*:?\s*(\d{2})/(\d{2})/(\d{4})(?:\s+(\d{2}):(\d{2}))?', caseSensitive: false)
            .firstMatch(text);
    if (m == null) return null;
    final d = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final y = int.parse(m.group(3)!);
    final h = m.group(4) == null ? 0 : int.parse(m.group(4)!);
    final mi = m.group(5) == null ? 0 : int.parse(m.group(5)!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    return DateTime(y, mo, d, h, mi);
  }

  /// "10,98" → 1098; "1.234,56" → 123456; "10.98" → 1098.
  static int? parseMoneyCents(String raw) {
    final v = _parseNumber(raw);
    return v == null ? null : (v * 100).round();
  }

  /// Quantities: "2", "0,532", and Minas' "1.0000" (dot as decimal mark).
  static double? parseQuantity(String raw) => _parseNumber(raw);

  static double? _parseNumber(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(s);
  }

  /// Visible text of an HTML fragment: tags dropped, entities decoded,
  /// whitespace collapsed.
  static String htmlToText(String html) {
    final noScripts = html.replaceAll(
      RegExp(r'<(script|style)[^>]*>.*?</\1>', caseSensitive: false, dotAll: true),
      ' ',
    );
    final noTags = noScripts.replaceAll(RegExp(r'<[^>]*>'), ' ');
    return decodeEntities(noTags).replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static const Map<String, String> _named = {
    'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': ' ',
    'aacute': 'á', 'agrave': 'à', 'acirc': 'â', 'atilde': 'ã',
    'eacute': 'é', 'ecirc': 'ê', 'iacute': 'í', 'oacute': 'ó', 'ocirc': 'ô', 'otilde': 'õ',
    'uacute': 'ú', 'uuml': 'ü', 'ccedil': 'ç',
    'Aacute': 'Á', 'Agrave': 'À', 'Acirc': 'Â', 'Atilde': 'Ã',
    'Eacute': 'É', 'Ecirc': 'Ê', 'Iacute': 'Í', 'Oacute': 'Ó', 'Ocirc': 'Ô', 'Otilde': 'Õ',
    'Uacute': 'Ú', 'Ccedil': 'Ç', 'ordm': 'º', 'ordf': 'ª',
  };

  static String decodeEntities(String s) {
    return s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
      final e = m.group(1)!;
      if (e.startsWith('#x') || e.startsWith('#X')) {
        final code = int.tryParse(e.substring(2), radix: 16);
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      if (e.startsWith('#')) {
        final code = int.tryParse(e.substring(1));
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      return _named[e] ?? m.group(0)!;
    });
  }
}
