import 'dart:io';

import 'package:flutter/services.dart';

class NativeImageCompressor {
  static const MethodChannel _channel =
      MethodChannel('br.app.dispensalivre/image_compressor');

  static Future<Uint8List?> compressFile(
    String path, {
    int maxDim = 720,
    int quality = 75,
    int maxBytes = 280 * 1024,
  }) async {
    try {
      final result = await _channel.invokeMethod<Uint8List>(
        'compressToJpeg',
        {
          'path': path,
          'maxDim': maxDim,
          'quality': quality,
          'maxBytes': maxBytes,
        },
      );
      if (result != null && result.isNotEmpty) {
        return result;
      }
    } on MissingPluginException {
      // Fallback for unit tests or non-Android platforms
    } catch (_) {
      // Fall through to raw file fallback if small enough
    }

    final file = File(path);
    if (!await file.exists()) return null;
    final raw = await file.readAsBytes();
    if (raw.isEmpty || raw.length > maxBytes) return null;
    return raw;
  }
}
