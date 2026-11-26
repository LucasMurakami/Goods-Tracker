import 'dart:async';
import 'package:flutter/services.dart';

class FeedbackService {
  FeedbackService._();

  /// Haptic feedback for successful operations
  static Future<void> success() async {
    try {
      unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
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
