class RecipeSafetyReport {
  final bool passed;
  final List<String> missingRequired;
  final List<String> forbiddenFound;
  final List<String> templateViolations;

  const RecipeSafetyReport({
    required this.passed,
    required this.missingRequired,
    required this.forbiddenFound,
    required this.templateViolations,
  });

  List<String> get allReasons => [
        ...missingRequired.map((m) => 'Missing: $m'),
        ...forbiddenFound.map((f) => 'Disallowed: $f'),
        ...templateViolations,
      ];
}

class RecipeSafetyEngine {
  static const Map<String, List<String>> aliases = {
    'moong dal': [
      'moong dal',
      'moong daal',
      'mung dal',
      'mung daal',
      'yellow moong',
      'split moong',
      'green gram',
      'pesarattu',
      'cheela',
    ],
    'toor dal': ['toor dal', 'arhar dal', 'pigeon pea'],
    'palak': ['palak', 'spinach', 'saag'],
    'bhindi': ['bhindi', 'okra', 'ladyfinger', 'ladies finger'],
    'paneer': ['paneer', 'cottage cheese'],
    'red chili powder': [
      'red chili powder',
      'red chilli powder',
      'chili powder',
      'chilli powder',
      'lal mirch',
    ],
    'eggs': ['egg', 'eggs', 'anda', 'omelette', 'bhurji', 'frittata'],
  };

  static const Set<String> nonVegTokens = {
    'egg',
    'eggs',
    'anda',
    'omelette',
    'bhurji',
    'chicken',
    'mutton',
    'lamb',
    'beef',
    'pork',
    'fish',
    'shrimp',
    'prawn',
    'bacon',
    'ham',
    'meat',
  };

  static String normalize(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    for (final entry in aliases.entries) {
      if (entry.value.any((a) => cleaned == a || cleaned.contains(a))) {
        return entry.key;
      }
    }
    if (cleaned.endsWith('es') && cleaned.length > 4) {
      return cleaned.substring(0, cleaned.length - 2);
    }
    if (cleaned.endsWith('s') && cleaned.length > 3) {
      return cleaned.substring(0, cleaned.length - 1);
    }
    return cleaned;
  }

  static bool _containsToken(String corpus, String token) {
    final t = token.trim().toLowerCase();
    if (t.isEmpty) return false;
    if (corpus.contains(t)) return true;
    return RegExp(r'\b' + RegExp.escape(t) + r's?\b').hasMatch(corpus);
  }

  static Set<String> inferForbidden(List<String> requiredIngredients) {
    final reqLower = requiredIngredients.map((e) => e.toLowerCase()).join(' ');
    final userAskedNonVeg =
        nonVegTokens.any((token) => _containsToken(reqLower, token));
    return userAskedNonVeg ? const <String>{} : nonVegTokens;
  }

  static RecipeSafetyReport audit({
    required String title,
    required List<String> ingredients,
    required List<String> steps,
    required List<String> requiredIngredients,
    bool blockGenericSkillet = true,
  }) {
    final corpus = [title, ...ingredients, ...steps].join(' ').toLowerCase();
    final titleLower = title.toLowerCase();
    final forbidden = inferForbidden(requiredIngredients);

    final missing = <String>[];
    final reqKeys = <String>{};

    for (final raw in requiredIngredients) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      final norm = normalize(clean);
      reqKeys.add(norm);
      final terms = <String>{clean.toLowerCase(), norm, ...?aliases[norm]};
      if (!terms.any((t) => _containsToken(corpus, t))) {
        missing.add(clean);
      }
    }

    final foundForbidden = <String>[];
    for (final token in forbidden) {
      if (_containsToken(corpus, token)) {
        foundForbidden.add(token);
      }
    }

    final templateViolations = <String>[];
    if (blockGenericSkillet &&
        titleLower.contains('skillet') &&
        !reqKeys.any((k) => k.contains('skillet'))) {
      templateViolations.add('Generic skillet template blocked');
    }

    return RecipeSafetyReport(
      passed: missing.isEmpty &&
          foundForbidden.isEmpty &&
          templateViolations.isEmpty,
      missingRequired: missing,
      forbiddenFound: foundForbidden,
      templateViolations: templateViolations,
    );
  }
}