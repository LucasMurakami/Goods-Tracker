/// The QR code printed at the bottom of a Brazilian consumer receipt (NFC-e).
///
/// It is a link to the state tax office (SEFAZ) page that lists the purchase,
/// carrying the 44-digit access key:
/// `https://…gov.br/…?p=<chave>|2|1|1|<hash>` (version 2) or
/// `https://…gov.br/…?chNFe=<chave>&nVersao=100…` (version 1).
class NfceQrCode {
  final Uri url;
  final String accessKey;

  const NfceQrCode._(this.url, this.accessKey);

  /// Two-digit IBGE code of the state that issued the receipt (35 = SP).
  String get stateCode => accessKey.substring(0, 2);

  /// Returns null for anything that is not an NFC-e/NF-e link on an official
  /// government host (`*.gov.br`): the app only ever fetches tax-office pages.
  static NfceQrCode? tryParse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final uri = Uri.tryParse(text);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) return null;
    if (!isOfficialHost(uri.host)) return null;

    final key = _findAccessKey(text);
    if (key == null) return null;
    return NfceQrCode._(uri, key);
  }

  static bool isOfficialHost(String host) {
    final h = host.toLowerCase();
    return h == 'gov.br' || h.endsWith('.gov.br');
  }

  static String? _findAccessKey(String text) {
    final decoded = Uri.decodeFull(text.replaceAll('+', ' '));
    // ?p=<44 digits>|… or chNFe=<44 digits>; some printers break the key with spaces.
    final candidates = RegExp(r'(?:[?&](?:p|chNFe)=)([\d ]{44,60})').allMatches(decoded);
    for (final m in candidates) {
      final digits = m.group(1)!.replaceAll(' ', '');
      if (digits.length >= 44) {
        final key = digits.substring(0, 44);
        if (isValidAccessKey(key)) return key;
      }
    }
    return null;
  }

  /// Checks length, model (55 = NF-e, 65 = NFC-e) and the mod-11 check digit.
  static bool isValidAccessKey(String key) {
    if (!RegExp(r'^\d{44}$').hasMatch(key)) return false;
    final model = key.substring(20, 22);
    if (model != '65' && model != '55') return false;
    var weight = 2;
    var sum = 0;
    for (var i = 42; i >= 0; i--) {
      sum += int.parse(key[i]) * weight;
      weight = weight == 9 ? 2 : weight + 1;
    }
    final rest = sum % 11;
    final dv = rest < 2 ? 0 : 11 - rest;
    return dv == int.parse(key[43]);
  }
}
