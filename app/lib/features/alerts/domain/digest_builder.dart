class DigestItem {
  final String name;
  final DateTime? expirationDate;

  const DigestItem({
    required this.name,
    this.expirationDate,
  });
}

class DigestNotificationContent {
  final String title;
  final String body;

  const DigestNotificationContent({
    required this.title,
    required this.body,
  });
}

class DigestBuilder {
  DigestBuilder._();

  /// Builds the daily notification digest for a specific day.
  /// Only alerts for items expiring within 7 days or already expired / expiring today.
  static DigestNotificationContent? buildDigest({
    required DateTime targetDate,
    required List<DigestItem> items,
  }) {
    final startOfTargetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final in7Days = startOfTargetDay.add(const Duration(days: 7));

    // Filter items relevant for today's digest:
    // Items that are expired or expire within 7 days from targetDate
    final relevantItems = items.where((it) {
      if (it.expirationDate == null) return false;
      final expiryDay = DateTime(
        it.expirationDate!.year,
        it.expirationDate!.month,
        it.expirationDate!.day,
      );
      return !expiryDay.isAfter(in7Days);
    }).toList();

    if (relevantItems.isEmpty) return null;

    // Check if there are items expiring today or already expired
    final urgentToday = relevantItems.where((it) {
      final expiryDay = DateTime(
        it.expirationDate!.year,
        it.expirationDate!.month,
        it.expirationDate!.day,
      );
      return !expiryDay.isAfter(startOfTargetDay);
    }).toList();

    final totalCount = relevantItems.length;
    const maxShown = 3;
    final topNames = relevantItems.take(maxShown).map((e) => e.name).toList();
    final namesJoined = topNames.join(', ');

    final String prefix;
    if (urgentToday.length == totalCount && totalCount == 1) {
      prefix = '1 produto vence hoje:';
    } else if (totalCount == 1) {
      prefix = '1 produto vence esta semana:';
    } else {
      prefix = '$totalCount produtos vencem esta semana:';
    }

    final String body;
    if (totalCount > maxShown) {
      final remainder = totalCount - maxShown;
      body = '$prefix $namesJoined e mais $remainder.';
    } else {
      body = '$prefix $namesJoined.';
    }

    return DigestNotificationContent(
      title: 'Aviso de validade',
      body: body,
    );
  }
}
