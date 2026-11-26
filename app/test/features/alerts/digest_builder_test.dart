import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/alerts/domain/digest_builder.dart';

void main() {
  group('DigestBuilder tests', () {
    final today = DateTime(2026, 10, 7);

    test('returns null when there are no expiring or urgent items', () {
      final items = [
        DigestItem(name: 'Arroz', expirationDate: DateTime(2026, 12, 1)),
        const DigestItem(name: 'Feijão', expirationDate: null),
      ];

      final digest = DigestBuilder.buildDigest(
        targetDate: today,
        items: items,
      );

      expect(digest, isNull);
    });

    test('builds single item expiring message', () {
      final items = [
        DigestItem(name: 'Leite Integral', expirationDate: DateTime(2026, 10, 8)),
      ];

      final digest = DigestBuilder.buildDigest(
        targetDate: today,
        items: items,
      );

      expect(digest, isNotNull);
      expect(digest!.title, 'Aviso de validade');
      expect(digest.body, '1 produto vence esta semana: Leite Integral.');
    });

    test('builds message with 2 and 3 items correctly listed', () {
      final items = [
        DigestItem(name: 'Leite', expirationDate: DateTime(2026, 10, 8)),
        DigestItem(name: 'Iogurte', expirationDate: DateTime(2026, 10, 9)),
      ];

      final digest2 = DigestBuilder.buildDigest(
        targetDate: today,
        items: items,
      );

      expect(digest2, isNotNull);
      expect(digest2!.body, '2 produtos vencem esta semana: Leite, Iogurte.');

      final items3 = [
        ...items,
        DigestItem(name: 'Queijo', expirationDate: DateTime(2026, 10, 10)),
      ];

      final digest3 = DigestBuilder.buildDigest(
        targetDate: today,
        items: items3,
      );

      expect(digest3, isNotNull);
      expect(digest3!.body, '3 produtos vencem esta semana: Leite, Iogurte, Queijo.');
    });

    test('limits to 3 names and adds remainder count when more than 3 items', () {
      final items = [
        DigestItem(name: 'Leite', expirationDate: DateTime(2026, 10, 8)),
        DigestItem(name: 'Iogurte', expirationDate: DateTime(2026, 10, 9)),
        DigestItem(name: 'Queijo', expirationDate: DateTime(2026, 10, 10)),
        DigestItem(name: 'Manteiga', expirationDate: DateTime(2026, 10, 11)),
        DigestItem(name: 'Presunto', expirationDate: DateTime(2026, 10, 12)),
      ];

      final digest = DigestBuilder.buildDigest(
        targetDate: today,
        items: items,
      );

      expect(digest, isNotNull);
      expect(digest!.body, '5 produtos vencem esta semana: Leite, Iogurte, Queijo e mais 2.');
    });

    test('highlights items expiring today or already expired', () {
      final items = [
        DigestItem(name: 'Pão de Forma', expirationDate: DateTime(2026, 10, 7)),
      ];

      final digest = DigestBuilder.buildDigest(
        targetDate: today,
        items: items,
      );

      expect(digest, isNotNull);
      expect(digest!.body, '1 produto vence hoje: Pão de Forma.');
    });
  });
}
