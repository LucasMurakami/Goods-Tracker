import 'package:flutter_test/flutter_test.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';

void main() {
  group('AppCategories.guessFromName', () {
    test('matches common Brazilian products, ignoring accents and case', () {
      expect(AppCategories.guessFromName('Feijão Carioca'), 'grains');
      expect(AppCategories.guessFromName('ARROZ BRANCO TIPO 1'), 'grains');
      expect(AppCategories.guessFromName('Leite Integral'), 'dairy');
      expect(AppCategories.guessFromName('Pão de Forma'), 'bakery');
      expect(AppCategories.guessFromName('cafe'), 'beverages');
      expect(AppCategories.guessFromName('Frango em Cubos'), 'meat');
      expect(AppCategories.guessFromName('Sabonete Dove'), 'hygiene');
    });

    test('plural forms match singular keywords', () {
      expect(AppCategories.guessFromName('Ovos brancos'), 'dairy');
      expect(AppCategories.guessFromName('Biscoitos recheados'), 'snacks');
    });

    test('more matching words win over a single shared word', () {
      // "batata" is produce, but "batata frita" is a frozen product.
      expect(AppCategories.guessFromName('Batata frita congelada'), 'frozen');
    });

    test('the first word decides ties (the noun comes first in pt-BR)', () {
      expect(AppCategories.guessFromName('Molho de tomate'), 'canned');
    });

    test('reads the shorthand printed on store receipts', () {
      expect(AppCategories.guessFromName('Bisc rech choc 140 g'), 'snacks');
      expect(AppCategories.guessFromName('Lte int piracanjuba 1 L'), 'dairy');
      expect(AppCategories.guessFromName('Refrig coca cola 2 L'), 'beverages');
      expect(AppCategories.guessFromName('Cr dent colgate 90 g'), 'hygiene');
      expect(AppCategories.guessFromName('Pap hig neve 12'), 'hygiene');
      expect(AppCategories.guessFromName('File peito frgo kg'), 'meat');
      expect(AppCategories.guessFromName('Feij carioca 1 kg'), 'grains');
      expect(AppCategories.guessFromName('Lte cond moça 395 g'), 'dairy');
      expect(AppCategories.guessFromName('Desodor aero rexona'), 'hygiene', reason: 'words cut short still match');
    });

    test('returns null when nothing matches or input is blank', () {
      expect(AppCategories.guessFromName('Xyzw'), isNull);
      expect(AppCategories.guessFromName('   '), isNull);
      expect(AppCategories.guessFromName('de da do'), isNull);
    });
  });

  group('AppCategories.defaultLocationFor', () {
    test('suggests where each kind of product is usually kept', () {
      expect(AppCategories.defaultLocationFor('dairy'), 'fridge');
      expect(AppCategories.defaultLocationFor('meat'), 'fridge');
      expect(AppCategories.defaultLocationFor('frozen'), 'freezer');
      expect(AppCategories.defaultLocationFor('hygiene'), 'lavabo');
      expect(AppCategories.defaultLocationFor('grains'), 'pantry');
      expect(AppCategories.defaultLocationFor(null), 'pantry');
    });
  });
}
