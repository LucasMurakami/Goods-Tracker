import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

enum ExpiryUrgency {
  ok,
  attention,
  urgent,
  expired,
  noDate,
}

class ExpiryCategoryWindow {
  final int attentionDays;
  final int urgentDays;

  const ExpiryCategoryWindow({
    required this.attentionDays,
    required this.urgentDays,
  });
}

class ExpiryStatus {
  ExpiryStatus._();

  static ExpiryCategoryWindow getWindow(String? categoryKey) {
    final cat = AppCategories.get(categoryKey);
    return ExpiryCategoryWindow(
      attentionDays: cat.attentionDays,
      urgentDays: cat.urgentDays,
    );
  }

  /// Calculates days remaining between today and target expiration date (normalized to date-only).
  static int daysRemaining({
    required DateTime today,
    required DateTime expirationDate,
  }) {
    final t = DateTime(today.year, today.month, today.day);
    final e = DateTime(expirationDate.year, expirationDate.month, expirationDate.day);
    return e.difference(t).inDays;
  }

  static ExpiryUrgency calculateUrgency({
    required DateTime today,
    DateTime? expirationDate,
    String? categoryKey,
  }) {
    if (expirationDate == null) {
      return ExpiryUrgency.noDate;
    }

    final diff = daysRemaining(today: today, expirationDate: expirationDate);

    if (diff < 0) {
      return ExpiryUrgency.expired;
    }

    final window = getWindow(categoryKey);

    if (diff <= window.urgentDays) {
      return ExpiryUrgency.urgent;
    } else if (diff <= window.attentionDays) {
      return ExpiryUrgency.attention;
    } else {
      return ExpiryUrgency.ok;
    }
  }
}
