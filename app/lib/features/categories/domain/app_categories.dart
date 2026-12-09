import 'package:flutter/material.dart';

class CategoryDefinition {
  final String key;
  final String label;
  final IconData icon;
  final Color color;
  final int attentionDays;
  final int urgentDays;
  final int sortOrder;
  final String keywords;

  const CategoryDefinition({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.attentionDays,
    required this.urgentDays,
    required this.sortOrder,
    required this.keywords,
  });
}

class AppCategories {
  AppCategories._();

  static const CategoryDefinition defaultCategory = CategoryDefinition(
    key: 'other',
    label: 'Outros',
    icon: Icons.shopping_bag_outlined,
    color: Color(0xFF2E6930),
    attentionDays: 7,
    urgentDays: 2,
    sortOrder: 11,
    keywords: 'outros variados diversos utilidades',
  );

  static const List<CategoryDefinition> all = [
    CategoryDefinition(
      key: 'dairy',
      label: 'Laticínios e ovos',
      icon: Icons.egg_alt_outlined,
      color: Color(0xFF1976D2), // Colors.blue.shade700
      attentionDays: 3,
      urgentDays: 1,
      sortOrder: 1,
      keywords: 'laticinios e ovos leite queijo manteiga margarina iogurte nata creme de leite ovo ovos requeijao muçarela mussarela muzzarela prato parmesao coalhada bebida lactea leite condensado',
    ),
    CategoryDefinition(
      key: 'meat',
      label: 'Carnes e peixes',
      icon: Icons.restaurant,
      color: Color(0xFFD32F2F), // Colors.red.shade700
      attentionDays: 2,
      urgentDays: 1,
      sortOrder: 2,
      keywords: 'carnes e peixes frango boi bovina bovino carne peixe suino suina linguica presunto mortadela salsicha salame bacon peito coxa sobrecoxa file patinho acem picanha costela moida pescados aves tilapia salmao',
    ),
    CategoryDefinition(
      key: 'bakery',
      label: 'Pães e bolos',
      icon: Icons.bakery_dining_outlined,
      color: Color(0xFFF57F17), // Colors.amber.shade800
      attentionDays: 2,
      urgentDays: 1,
      sortOrder: 3,
      keywords: 'paes e bolos padaria pao bolo torrada bisnaguinha bisnaga croissant sonho broa panetone',
    ),
    CategoryDefinition(
      key: 'produce',
      label: 'Frutas e verduras',
      icon: Icons.eco_outlined,
      color: Color(0xFF388E3C), // Colors.green.shade700
      attentionDays: 3,
      urgentDays: 1,
      sortOrder: 4,
      keywords: 'frutas e verduras hortifruti legumes folhas maca banana tomate batata cebola alho cenoura alface laranja limao mamao abacaxi uva pera melancia melao manga morango abacate abobrinha abobora pepino pimentao brocolis couve repolho chuchu mandioca beterraba',
    ),
    CategoryDefinition(
      key: 'frozen',
      label: 'Congelados',
      icon: Icons.ac_unit_outlined,
      color: Color(0xFF0097A7), // Colors.cyan.shade700
      attentionDays: 14,
      urgentDays: 3,
      sortOrder: 5,
      keywords: 'congelados congelado congelada pizza sorvete picole hamburguer nuggets lasanha batata frita prato pronto freezer',
    ),
    CategoryDefinition(
      key: 'beverages',
      label: 'Bebidas',
      icon: Icons.local_cafe_outlined,
      color: Color(0xFF00796B), // Colors.teal.shade700
      attentionDays: 14,
      urgentDays: 3,
      sortOrder: 6,
      keywords: 'bebidas suco nectar cafe cha agua mineral refrigerante cerveja vinho energetico isotonico drink achocolatado coca guarana pepsi fanta sprite kombucha',
    ),
    CategoryDefinition(
      key: 'grains',
      label: 'Grãos, massas e açúcares',
      icon: Icons.grain_outlined,
      color: Color(0xFF6D4C41), // Colors.brown.shade600
      attentionDays: 30,
      urgentDays: 7,
      sortOrder: 7,
      keywords: 'graos e massas arroz feijao macarrao espaguete penne parafuso lasanha aveia trigo milho farinha fuba lentilha grao de bico acucar acucares adocante cristal refinado mascavo demerara cereal granola',
    ),
    CategoryDefinition(
      key: 'canned',
      label: 'Enlatados',
      icon: Icons.inventory_2_outlined,
      color: Color(0xFF455A64), // Colors.blueGrey.shade700
      attentionDays: 30,
      urgentDays: 7,
      sortOrder: 8,
      keywords: 'enlatados conservas atum sardinha milho ervilha molho palmito azeitona champignon extrato',
    ),
    CategoryDefinition(
      key: 'condiments',
      label: 'Molhos e temperos',
      icon: Icons.soup_kitchen_outlined,
      color: Color(0xFFE64A19), // Colors.deepOrange.shade700
      attentionDays: 30,
      urgentDays: 7,
      sortOrder: 9,
      keywords: 'molhos e temperos condimentos sal pimenta azeite oleo vinagre shoyu maionese ketchup mostarda oregano alho tempero caldo',
    ),
    CategoryDefinition(
      key: 'snacks',
      label: 'Biscoitos e doces',
      icon: Icons.cookie_outlined,
      color: Color(0xFF7B1FA2), // Colors.purple.shade700
      attentionDays: 14,
      urgentDays: 3,
      sortOrder: 10,
      keywords: 'biscoitos biscoito e doces bolacha wafer salgadinho chocolate bombom bala chiclete pipoca amendoim cookies sobremesa doce gelatina guloseimas',
    ),
    CategoryDefinition(
      key: 'hygiene',
      label: 'Higiene e limpeza',
      icon: Icons.clean_hands_outlined,
      color: Color(0xFF00897B), // Colors.teal.shade700
      attentionDays: 60,
      urgentDays: 15,
      sortOrder: 11,
      keywords: 'higiene limpeza sabonete sabao pasta de dente creme dental shampoo condicionador desodorante papel higienico toalha guardanapo detergente amaciante desinfetante sanitaria alvejante limpador multiuso esponja escova bucha absorvente fralda algodao lavabo',
    ),
    defaultCategory,
  ];

  static CategoryDefinition get(String? key) {
    if (key == null) return defaultCategory;
    return all.firstWhere((cat) => cat.key.toLowerCase() == key.toLowerCase(), orElse: () => defaultCategory);
  }

  static String labelFor(String? key) => get(key).label;

  static IconData iconFor(String? key) => get(key).icon;

  static Color colorFor(String? key) => get(key).color;

  static String keywordsFor(String? key) => get(key).keywords;

  static const Set<String> _stopWords = {
    'e',
    'de',
    'da',
    'do',
    'das',
    'dos',
    'com',
    'sem',
    'em',
    'para',
    'tipo',
    'a',
    'o',
    'un',
  };

  static const Map<String, String> _diacritics = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };

  /// Lower-cases and strips accents so "Feijão" matches the keyword "feijao".
  static String normalize(String text) {
    final lower = text.toLowerCase();
    final buf = StringBuffer();
    for (final ch in lower.split('')) {
      buf.write(_diacritics[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Shorthand printed on store receipts (NFC-e lines are cut to ~20
  /// characters: "BISC RECH CHOC", "LTE INT", "REFRIG"), expanded before
  /// guessing so imported items get a category like scanned ones do.
  static const Map<String, String> _receiptShorthand = {
    'lte': 'leite',
    'qjo': 'queijo',
    'qj': 'queijo',
    'iog': 'iogurte',
    'mant': 'manteiga',
    'marg': 'margarina',
    'req': 'requeijao',
    'mus': 'mussarela',
    'muss': 'mussarela',
    'frgo': 'frango',
    'fgo': 'frango',
    'frang': 'frango',
    'bov': 'bovina',
    'sui': 'suino',
    'ling': 'linguica',
    'pres': 'presunto',
    'mort': 'mortadela',
    'salsic': 'salsicha',
    'bisc': 'biscoito',
    'bol': 'bolacha',
    'choc': 'chocolate',
    'salg': 'salgadinho',
    'refrig': 'refrigerante',
    'refri': 'refrigerante',
    'refr': 'refrigerante',
    'cerv': 'cerveja',
    'agua': 'agua',
    'ag': 'agua',
    'min': 'mineral',
    'sc': 'suco',
    'arr': 'arroz',
    'fei': 'feijao',
    'feij': 'feijao',
    'mac': 'macarrao',
    'macarr': 'macarrao',
    'far': 'farinha',
    'acuc': 'acucar',
    'acu': 'acucar',
    'sab': 'sabonete',
    'desod': 'desodorante',
    'deo': 'desodorante',
    'shamp': 'shampoo',
    'sh': 'shampoo',
    'cond': 'condicionador',
    'pap': 'papel',
    'hig': 'higienico',
    'det': 'detergente',
    'deterg': 'detergente',
    'amac': 'amaciante',
    'desinf': 'desinfetante',
    'sanit': 'sanitaria',
    'cr': 'creme',
    'dent': 'dental',
    'past': 'pasta',
    'temp': 'tempero',
    'mol': 'molho',
    'maion': 'maionese',
    'ext': 'extrato',
    'tom': 'tomate',
    'cong': 'congelado',
    'sorv': 'sorvete',
  };

  static List<String> _tokens(String text) =>
      normalize(text).split(RegExp(r'[^a-z0-9]+')).where((t) => t.length >= 2 && !_stopWords.contains(t)).toList();

  static bool _tokenMatches(String token, String keyword) =>
      token == keyword ||
      token == '${keyword}s' ||
      keyword == '${token}s' ||
      token == '${keyword}es' ||
      // A word cut short on a receipt ("DESODOR", "AMACIAN") still matches,
      // as long as enough of it is left to be unambiguous.
      (token.length >= 5 && keyword.length > token.length && keyword.startsWith(token));

  /// Suggests a category for a product typed by hand, so the user does not
  /// have to pick one ("Feijão Carioca" → grains). Returns null when no
  /// keyword matches. The first word weighs more because Brazilian product
  /// names start with the noun ("Molho de Tomate", "Pão de Forma").
  static String? guessFromName(String name) {
    final tokens = [for (final t in _tokens(name)) _receiptShorthand[t] ?? t];
    if (tokens.isEmpty) return null;

    String? bestKey;
    double bestScore = 0;
    for (final cat in all) {
      if (cat.key == defaultCategory.key) continue;
      final keywords = _tokens(cat.keywords);
      double score = 0;
      for (var i = 0; i < tokens.length; i++) {
        if (keywords.any((k) => _tokenMatches(tokens[i], k))) {
          score += i == 0 ? 1.5 : 1.0;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestKey = cat.key;
      }
    }
    return bestKey;
  }

  /// Where products of a category are usually kept, used as the pre-selected
  /// storage location in the add flow (the user can still change it).
  static String defaultLocationFor(String? key) {
    switch (key) {
      case 'dairy':
      case 'meat':
        return 'fridge';
      case 'frozen':
        return 'freezer';
      case 'hygiene':
        return 'lavabo';
      default:
        return 'pantry';
    }
  }

  /// Returns list of categories formatted for selection chips:
  /// [{'key': 'dairy', 'label': 'Laticínios e ovos'}, ...]
  static List<Map<String, String>> get selectionItems {
    return all.map((cat) => {'key': cat.key, 'label': cat.label}).toList();
  }

  /// Returns list for pantry filters with 'all' prepended
  static List<Map<String, String>> get filterItems {
    return [
      {'key': 'all', 'label': 'Todos'},
      ...selectionItems,
    ];
  }
}
