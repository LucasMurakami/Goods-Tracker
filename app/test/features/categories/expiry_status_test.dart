import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/categories/domain/expiry_status.dart';

void main() {
  group('ExpiryStatus calculations', () {
    final today = DateTime(2026, 10, 10);

    test('no date returns noDate urgency', () {
      final urgency = ExpiryStatus.calculateUrgency(
        today: today,
        expirationDate: null,
        categoryKey: 'dairy',
      );
      expect(urgency, ExpiryUrgency.noDate);
    });

    test('past date returns expired', () {
      final urgency = ExpiryStatus.calculateUrgency(
        today: today,
        expirationDate: DateTime(2026, 10, 9),
        categoryKey: 'dairy',
      );
      expect(urgency, ExpiryUrgency.expired);
    });

    test('dairy windows (urgent <= 1 day, attention <= 3 days)', () {
      // 0 days (today) -> urgent
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 10),
          categoryKey: 'dairy',
        ),
        ExpiryUrgency.urgent,
      );

      // 1 day (tomorrow) -> urgent
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 11),
          categoryKey: 'dairy',
        ),
        ExpiryUrgency.urgent,
      );

      // 2 days -> attention
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 12),
          categoryKey: 'dairy',
        ),
        ExpiryUrgency.attention,
      );

      // 3 days -> attention
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 13),
          categoryKey: 'dairy',
        ),
        ExpiryUrgency.attention,
      );

      // 4 days -> ok
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 14),
          categoryKey: 'dairy',
        ),
        ExpiryUrgency.ok,
      );
    });

    test('canned goods windows (urgent <= 7 days, attention <= 30 days)', () {
      // 5 days -> urgent
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 15),
          categoryKey: 'canned',
        ),
        ExpiryUrgency.urgent,
      );

      // 20 days -> attention
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 10, 30),
          categoryKey: 'canned',
        ),
        ExpiryUrgency.attention,
      );

      // 40 days -> ok
      expect(
        ExpiryStatus.calculateUrgency(
          today: today,
          expirationDate: DateTime(2026, 11, 20),
          categoryKey: 'canned',
        ),
        ExpiryUrgency.ok,
      );
    });
  });
}
