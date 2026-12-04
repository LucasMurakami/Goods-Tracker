import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:dispensa_livre/features/receipt_import/data/nfce_page_parser.dart';
import 'package:dispensa_livre/features/receipt_import/domain/nfce_qr_code.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';

enum ReceiptFetchError {
  /// No connection, timeout, or the tax-office site is down.
  network,

  /// The page loaded but no products could be read from it (layout not
  /// supported, or the portal asked for a captcha).
  unreadable,
}

class ReceiptFetchException implements Exception {
  final ReceiptFetchError error;
  const ReceiptFetchException(this.error);

  @override
  String toString() => 'ReceiptFetchException($error)';
}

/// Downloads the tax-office page a receipt QR code points to and reads the
/// purchase from it. Only official `*.gov.br` pages are ever requested.
class ReceiptFetcher {
  final http.Client client;
  final Duration timeout;

  ReceiptFetcher({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : client = client ?? http.Client();

  // Several portals refuse requests that do not look like a phone browser.
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml',
    'Accept-Language': 'pt-BR,pt;q=0.9',
  };

  Future<Receipt> fetch(NfceQrCode qr) async {
    var html = await _get(qr.url);
    var receipt = NfcePageParser.parse(html);

    // Some states wrap the receipt in an iframe: follow it once.
    if (receipt.lines.isEmpty) {
      final src = NfcePageParser.iframeSource(html);
      final next = src == null ? null : qr.url.resolve(src);
      if (next != null && NfceQrCode.isOfficialHost(next.host)) {
        html = await _get(next);
        receipt = NfcePageParser.parse(html);
      }
    }

    if (receipt.lines.isEmpty) throw const ReceiptFetchException(ReceiptFetchError.unreadable);
    return Receipt(
      accessKey: receipt.accessKey ?? qr.accessKey,
      storeName: receipt.storeName,
      issuedAt: receipt.issuedAt,
      lines: receipt.lines,
    );
  }

  Future<String> _get(Uri url) async {
    final http.Response response;
    try {
      response = await client.get(url, headers: _headers).timeout(timeout);
    } on TimeoutException {
      throw const ReceiptFetchException(ReceiptFetchError.network);
    } catch (_) {
      throw const ReceiptFetchException(ReceiptFetchError.network);
    }
    if (response.statusCode >= 500) throw const ReceiptFetchException(ReceiptFetchError.network);
    if (response.statusCode != 200) throw const ReceiptFetchException(ReceiptFetchError.unreadable);
    return decodeBody(response.bodyBytes);
  }

  /// Portals answer in UTF-8 or ISO-8859-1, often without saying which.
  static String decodeBody(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }
}
