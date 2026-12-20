import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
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
  final Duration retryDelay;

  ReceiptFetcher({
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
    this.retryDelay = const Duration(milliseconds: 400),
  }) : client = client ?? http.Client();

  // Several portals refuse requests that do not look like a phone browser.
  // Connection: close avoids reusing stale keep-alive sockets on first hit.
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml',
    'Accept-Language': 'pt-BR,pt;q=0.9',
    'Connection': 'close',
  };

  Future<Receipt> fetch(NfceQrCode qr) async {
    // Many state portals (e.g. RS) print http:// in the QR code, which Android
    // blocks as cleartext by default; try https:// first.
    final primaryUrl = qr.url.scheme == 'http' ? qr.url.replace(scheme: 'https') : qr.url;
    String html;
    try {
      html = await _getWithRetry(primaryUrl);
    } on ReceiptFetchException catch (e) {
      if (e.error == ReceiptFetchError.network && primaryUrl != qr.url) {
        html = await _getWithRetry(qr.url);
      } else {
        rethrow;
      }
    }

    var receipt = NfcePageParser.parse(html);

    // Some states wrap the receipt in an iframe: follow it once.
    if (receipt.lines.isEmpty) {
      final src = NfcePageParser.iframeSource(html);
      final next = src == null ? null : primaryUrl.resolve(src);
      if (next != null && NfceQrCode.isOfficialHost(next.host)) {
        html = await _getWithRetry(next);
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

  Future<String> _getWithRetry(Uri url) async {
    try {
      return await _get(url);
    } on ReceiptFetchException catch (e) {
      if (e.error != ReceiptFetchError.network) rethrow;
      await Future<void>.delayed(retryDelay);
      return _get(url);
    }
  }

  Future<String> _get(Uri url) async {
    var currentUrl = url;
    final cookies = <String, String>{};

    for (var hop = 0; hop <= 5; hop++) {
      final http.Response response;
      try {
        final req = http.Request('GET', currentUrl)
          ..followRedirects = false
          ..headers.addAll(_headers);
        if (cookies.isNotEmpty) {
          req.headers['Cookie'] = cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
        }
        final streamed = await client.send(req).timeout(timeout);
        response = await http.Response.fromStream(streamed).timeout(timeout);
      } on TimeoutException catch (e) {
        debugPrint('ReceiptFetcher._get timeout for $currentUrl: $e');
        throw const ReceiptFetchException(ReceiptFetchError.network);
      } catch (e) {
        debugPrint('ReceiptFetcher._get network error for $currentUrl: $e');
        throw const ReceiptFetchException(ReceiptFetchError.network);
      }

      final setCookie = response.headers['set-cookie'];
      if (setCookie != null && setCookie.isNotEmpty) {
        for (final part in setCookie.split(RegExp(r',(?=[^;]+=)'))) {
          final nv = part.split(';').first.trim();
          final eq = nv.indexOf('=');
          if (eq > 0) {
            cookies[nv.substring(0, eq).trim()] = nv.substring(eq + 1).trim();
          }
        }
      }

      if (response.statusCode >= 300 && response.statusCode < 400) {
        final loc = response.headers['location'];
        if (loc == null || loc.isEmpty) {
          throw const ReceiptFetchException(ReceiptFetchError.unreadable);
        }
        final next = currentUrl.resolve(loc);
        if (!NfceQrCode.isOfficialHost(next.host)) {
          throw const ReceiptFetchException(ReceiptFetchError.unreadable);
        }
        currentUrl = next;
        continue;
      }

      if (response.statusCode >= 500) {
        debugPrint('ReceiptFetcher._get HTTP ${response.statusCode} for $currentUrl');
        throw const ReceiptFetchException(ReceiptFetchError.network);
      }
      if (response.statusCode != 200) {
        debugPrint('ReceiptFetcher._get HTTP ${response.statusCode} for $currentUrl');
        throw const ReceiptFetchException(ReceiptFetchError.unreadable);
      }
      return decodeBody(response.bodyBytes);
    }

    throw const ReceiptFetchException(ReceiptFetchError.network);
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
