import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

class CameraImageConverter {
  CameraImageConverter._();

  static InputImage? toInputImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) {
    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;

    switch (deviceOrientation) {
      case DeviceOrientation.portraitUp:
        rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
        break;
      case DeviceOrientation.landscapeLeft:
        rotation = InputImageRotationValue.fromRawValue((sensorOrientation + 90) % 360);
        break;
      case DeviceOrientation.portraitDown:
        rotation = InputImageRotationValue.fromRawValue((sensorOrientation + 180) % 360);
        break;
      case DeviceOrientation.landscapeRight:
        rotation = InputImageRotationValue.fromRawValue((sensorOrientation + 270) % 360);
        break;
    }

    rotation ??= InputImageRotation.rotation0deg;

    final raw = image.format.raw;
    final int? rawFormat = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
    final format = rawFormat != null ? InputImageFormatValue.fromRawValue(rawFormat) : null;
    if (format == null) return null;

    final allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }
}
