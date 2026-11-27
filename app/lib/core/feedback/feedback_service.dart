import 'dart:async';
import 'package:flutter/services.dart';

/// Multi-sensory feedback (constitution III: success is confirmed with
/// visual + haptic + sound). Uses the platform's own click sound, so no audio
/// dependency or bundled asset is needed, and it respects the phone's
/// "touch sounds" setting.
class FeedbackService {
  FeedbackService._();

  /// Haptic + sound for successful operations (saved, scanned).
  static Future<void> success() async {
    try {
      unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
      unawaited(SystemSound.play(SystemSoundType.click).catchError((_) {}));
    } catch (_) {}
  }

  /// Haptic feedback for warnings/unclear scans
  static Future<void> warning() async {
    try {
      unawaited(HapticFeedback.heavyImpact().catchError((_) {}));
    } catch (_) {}
  }

  /// Subtle click feedback for selections and buttons
  static Future<void> selection() async {
    try {
      unawaited(HapticFeedback.selectionClick().catchError((_) {}));
    } catch (_) {}
  }
}
