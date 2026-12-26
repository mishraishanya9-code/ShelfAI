class RecipeSuggestion {
  final String title;
  final List<String> usedIngredients;
  final List<String> missingIngredients;
  final List<String> appliances;
  final List<String> seasoningSteps;
  final List<String> steps;
  final bool isDynamicFallback;
  final List<String> validationNotes;

  const RecipeSuggestion({
    required this.title,
    required this.usedIngredients,
    required this.missingIngredients,
    required this.appliances,
    required this.seasoningSteps,
    required this.steps,
    this.isDynamicFallback = false,
    this.validationNotes = const [],
  });
}

class RecipeGuardrail {
  static const Map<String, List<String>> _aliases = {
    'moong dal': ['moong dal', 'mung dal', 'yellow moong', 'split moong', 'pesarattu'],
    'bhindi': ['bhindi', 'okra', 'ladies finger', 'ladyfinger'],
    'palak': ['palak', 'spinach', 'saag'],
    'paneer': ['paneer', 'cottage cheese'],
    'toor dal': ['toor dal', 'arhar dal', 'pigeon pea'],
    'eggs': ['egg', 'eggs', 'anda', 'omelette', 'frittata'],
  };

  static String normalize(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    for (final entry in _aliases.entries) {
      if (entry.value.any((alias) => cleaned == alias || cleaned.contains(alias))) {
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

  static List<String> validate({
    required RecipeSuggestion recipe,
    required List<String> requiredIngredients,
    required List<String> excludedIngredients,
    bool blockGenericSkillet = true,
  }) {
    final violations = <String>[];
    final titleLower = recipe.title.toLowerCase();
    final corpus = [
      recipe.title,
      ...recipe.usedIngredients,
      ...recipe.seasoningSteps,
      ...recipe.steps,
    ].join(' ').toLowerCase();

    final requiredKeys = requiredIngredients.map(normalize).where((e) => e.isNotEmpty).toSet();

    if (blockGenericSkillet &&
        titleLower.contains('skillet') &&
        !requiredKeys.any((k) => k.contains('skillet'))) {
      violations.add('Rejected generic skillet template');
    }

    for (final raw in requiredIngredients) {
      final key = normalize(raw);
      if (key.isEmpty) continue;
      final terms = <String>{key, ...?(_aliases[key])};
      final matched = terms.any((t) => corpus.contains(t));
      if (!matched) {
        violations.add('Missing required ingredient: $raw');
      }
    }

    for (final raw in excludedIngredients) {
      final key = normalize(raw);
      if (key.isEmpty) continue;
      final terms = <String>{key, ...?(_aliases[key])};
      final hit = terms.any(
        (t) => RegExp(r'\b' + RegExp.escape(t) + r's?\b').hasMatch(corpus),
      );
      if (hit) {
        violations.add('Contains disallowed ingredient: $raw');
      }
    }

    return violations;
  }

  /// Never returns a hardcoded "skillet" dish; adapts to ANY required ingredients.
  static RecipeSuggestion buildDynamicFallback({
    required List<String> requiredIngredients,
    required List<String> excludedIngredients,
    List<String> violations = const [],
  }) {
    final cleanReq = requiredIngredients
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final primary = cleanReq.isEmpty ? 'Pantry Staples' : cleanReq.first;
    final primaryNorm = normalize(primary);
    final isDal = primaryNorm.contains('dal') || primaryNorm.contains('lentil');
    final isGrain = primaryNorm.contains('rice') || primaryNorm.contains('oats') || primaryNorm.contains('atta');

    final title = isDal
        ? '$primary Tadka & Khichdi Bowl'
        : isGrain
            ? 'Homestyle $primary Masala Bowl'
            : 'Homestyle $primary Sabzi';

    final appliances = isDal
        ? ['Pressure cooker or pot', 'Tadka pan']
        : ['Kadai or tawa', 'Mixing bowl'];

    final seasoning = [
      'Warm ghee or oil, splutter cumin seeds and hing, add turmeric and pinch of red chili, then fold into $primary.',
    ];

    final steps = [
      'Prep ${cleanReq.join(', ')} and rinse if needed.',
      if (isDal)
        'Pressure-cook $primary with water and turmeric until tender, then temper with the tadka.'
      else
        'Sauté $primary on medium heat until cooked through, season with salt and spices, and finish with herbs.',
    ];

    return RecipeSuggestion(
      title: title,
      usedIngredients: cleanReq.isEmpty ? ['Pantry items'] : cleanReq,
      missingIngredients: const ['Salt', 'Turmeric', 'Cumin seeds', 'Fresh coriander'],
      appliances: appliances,
      seasoningSteps: seasoning,
      steps: steps,
      isDynamicFallback: true,
      validationNotes: violations,
    );
  }
}