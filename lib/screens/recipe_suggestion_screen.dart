import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shelflife_meal_planner_dev/services/gemini_recipe_service.dart';

class _RecipeCardData {
  final String id;
  final String title;
  final String subtitle;
  final String tag;
  final int prepMinutes;
  final int calories;
  final List<String> ingredients;
  final List<String> expiringIngredients;
  final List<String> appliances;
  final List<String> steps;
  final Color accent;
  final IconData icon;
  final bool isAiGenerated;
  final bool isDynamicFallback;
  final String? matchedFromTitle;

  const _RecipeCardData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.prepMinutes,
    required this.calories,
    required this.ingredients,
    required this.expiringIngredients,
    required this.appliances,
    required this.steps,
    required this.accent,
    required this.icon,
    this.isAiGenerated = false,
    this.isDynamicFallback = false,
    this.matchedFromTitle,
  });
}

class _RecipeGuardrail {
  static const Map<String, List<String>> _aliases = {
    'moong dal': [
      'moong dal',
      'moong daal',
      'mung dal',
      'mung daal',
      'yellow moong',
      'split moong',
      'pesarattu',
      'cheela',
    ],
    'bhindi': ['bhindi', 'okra', 'ladies finger', 'ladyfinger'],
    'palak': ['palak', 'spinach', 'saag'],
    'paneer': ['paneer', 'cottage cheese'],
    'toor dal': ['toor dal', 'arhar dal', 'pigeon pea'],
    'eggs': ['egg', 'eggs', 'anda', 'omelette', 'frittata'],
  };

  static List<String> aliasesFor(String normalizedKey) =>
      _aliases[normalizedKey] ?? const [];

  static String normalize(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    for (final entry in _aliases.entries) {
      if (entry.value
          .any((alias) => cleaned == alias || cleaned.contains(alias))) {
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
    required _RecipeCardData recipe,
    required List<String> requiredIngredients,
    bool blockGenericSkillet = true,
  }) {
    final violations = <String>[];
    final titleLower = recipe.title.toLowerCase();
    final corpus = [
      recipe.title,
      ...recipe.ingredients,
      ...recipe.steps,
    ].join(' ').toLowerCase();

    final requiredKeys =
        requiredIngredients.map(normalize).where((e) => e.isNotEmpty).toSet();

    if (blockGenericSkillet &&
        titleLower.contains('skillet') &&
        !requiredKeys.any((k) => k.contains('skillet'))) {
      violations.add('Rejected generic skillet template');
    }

    for (final raw in requiredIngredients) {
      final key = normalize(raw);
      if (key.isEmpty) continue;
      final terms = <String>{key, ...aliasesFor(key)};
      final matched = terms.any((t) => corpus.contains(t));
      if (!matched) {
        violations.add('Missing required ingredient: $raw');
      }
    }

    return violations;
  }
}

class RecipeSuggestionScreen extends StatefulWidget {
  final List<String> priorityIngredients;

  const RecipeSuggestionScreen({
    super.key,
    this.priorityIngredients = const ['spinach', 'tomato', 'milk', 'banana'],
  });

  @override
  State<RecipeSuggestionScreen> createState() => _RecipeSuggestionScreenState();
}

class _RecipeSuggestionScreenState extends State<RecipeSuggestionScreen> {
  static const String _prefsPlannedKey = 'shelflife_planned_recipe_ids';
  static const String _prefsCookedKey = 'shelflife_cooked_recipe_ids';
  static const String _prefsRemovedKey = 'shelflife_removed_recipe_ids';

  final GeminiRecipeService _geminiService = GeminiRecipeService();

  String _selectedFilter = 'All';
  String _searchQuery = '';
  bool _isGeneratingAi = false;
  final Set<String> _cookedIds = {};
  final Set<String> _loggedCookedIds = {};
  final Set<String> _removedIds = {};
  final List<_RecipeCardData> _aiRecipes = [];
  final Map<String, Set<int>> _checkedStepsByRecipe = {};

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _aiIngredientsController = TextEditingController();
  final FocusNode _aiInputFocusNode = FocusNode();

  static const List<_RecipeCardData> _builtInRecipes = [
    _RecipeCardData(
      id: 'r1',
      title: 'Palak & Cherry Tomato Tadka Stir-Fry',
      subtitle: 'Jeera-garlic tadka tossed with juicy tomatoes & tender palak',
      tag: 'Expiring Soon',
      prepMinutes: 15,
      calories: 240,
      ingredients: [
        'Spinach (Palak)',
        'Tomato',
        'Garlic',
        'Ghee / Oil',
        'Cumin (Jeera)',
        'Haldi & Red Chili',
        'Salt & Lemon',
      ],
      expiringIngredients: ['spinach', 'tomato'],
      appliances: ['Gas Stove / Induction', 'Kadai / Skillet'],
      steps: [
        'Wash palak leaves thoroughly in cold water so grit settles, drain well, and roughly chop; halve cherry tomatoes and finely mince garlic.',
        'Heat 1 tbsp ghee or oil in a kadai over medium heat; add 1 tsp jeera (cumin) and let it crackle for 20 seconds.',
        'Add minced garlic and stir for 30 seconds until aromatic without browning; add a pinch of haldi and red chili powder, stirring for 10 seconds so spices bloom.',
        'Add halved tomatoes with salt to taste and cook for 4–5 minutes until soft and slightly jammy.',
        'Add chopped palak in batches, toss for 2 minutes until just wilted, turn off heat, squeeze a few drops of lemon juice, taste, adjust salt, and serve hot.',
      ],
      accent: Color(0xFF1B8A5A),
      icon: Icons.eco_rounded,
    ),
    _RecipeCardData(
      id: 'r2',
      title: 'Creamy Banana Oat Smoothie Bowl',
      subtitle: 'Velvety breakfast bowl made in under 10 minutes',
      tag: 'Quick (< 20m)',
      prepMinutes: 10,
      calories: 320,
      ingredients: [
        'Banana',
        'Milk',
        'Rolled Oats',
        'Chia Seeds',
        'Honey / Cardamom',
      ],
      expiringIngredients: ['banana', 'milk'],
      appliances: ['Blender / Mixer'],
      steps: [
        'Peel the ripe banana and slice it, keeping 4–5 neat slices aside for garnishing.',
        'Pour chilled milk into the blender jar, add the sliced banana, rolled oats, and a pinch of cardamom powder if desired.',
        'Blend on high for 45–60 seconds until thick, creamy, and completely smooth.',
        'Pour into a bowl and finish with reserved banana slices, chia seeds, and a drizzle of honey.',
      ],
      accent: Color(0xFFD97706),
      icon: Icons.blender_rounded,
    ),
    _RecipeCardData(
      id: 'r3',
      title: 'Paneer & Palak Masala Wraps',
      subtitle: 'Spiced paneer-spinach bhaji rolled in warm whole-wheat rotis',
      tag: 'High Protein',
      prepMinutes: 20,
      calories: 410,
      ingredients: [
        'Paneer',
        'Spinach (Palak)',
        'Whole-Wheat Roti',
        'Onion & Ginger-Garlic',
        'Jeera, Haldi & Garam Masala',
        'Salt & Coriander',
      ],
      expiringIngredients: ['spinach'],
      appliances: ['Gas Stove / Induction', 'Tawa / Pan'],
      steps: [
        'Dice paneer into small cubes, finely chop onion and fresh coriander, and roughly chop palak.',
        'Heat 1 tbsp oil or ghee in a pan on medium heat; add 1/2 tsp jeera, then sauté chopped onion and ginger-garlic for 2–3 minutes until golden-translucent.',
        'Lower heat slightly and season with 1/4 tsp haldi, 1/2 tsp garam masala, chili powder, and salt; stir for 20 seconds, then toss in paneer cubes for 2 minutes.',
        'Fold in chopped palak and cook for 1–2 minutes until wilted, then turn off heat and stir in fresh coriander.',
        'Warm rotis on a tawa for 20–30 seconds per side until soft, spoon the paneer-palak masala along the center, roll tightly, and serve warm.',
      ],
      accent: Color(0xFF0F766E),
      icon: Icons.lunch_dining_rounded,
    ),
    _RecipeCardData(
      id: 'r4',
      title: 'Spiced Tomato & Pepper Skillet',
      subtitle: 'Rich simmered tomato masala ready for toasted bread',
      tag: 'Expiring Soon',
      prepMinutes: 18,
      calories: 295,
      ingredients: [
        'Tomato',
        'Bell Pepper',
        'Garlic',
        'Jeera, Paprika & Garam Masala',
        'Salt & Pinch of Sugar',
        'Bread',
      ],
      expiringIngredients: ['tomato'],
      appliances: ['Gas Stove / Induction', 'Deep Skillet', 'Toaster / Tawa'],
      steps: [
        'Chop tomatoes and bell pepper into bite-sized pieces and mince the garlic.',
        'Warm 1 tbsp oil in a deep skillet on medium heat; add jeera and garlic and sauté for 30–40 seconds until fragrant.',
        'Add bell pepper and cook for 2–3 minutes until slightly tender.',
        'Add chopped tomatoes, paprika, a pinch of garam masala, salt, and a tiny pinch of sugar to balance acidity; simmer on low-medium for 8–10 minutes until thick.',
        'Toast bread slices on a tawa or toaster until crisp, spoon the hot masala into a bowl, garnish with herbs, and serve.',
      ],
      accent: Color(0xFFE05A2B),
      icon: Icons.soup_kitchen_rounded,
    ),
    _RecipeCardData(
      id: 'r5',
      title: 'Moong Dal & Palak Cheela',
      subtitle: 'Golden spiced savory crepes packed with plant protein',
      tag: 'High Protein',
      prepMinutes: 16,
      calories: 275,
      ingredients: [
        'Moong Dal Batter',
        'Spinach (Palak)',
        'Green Chili & Ginger',
        'Haldi, Ajwain & Hing',
        'Salt & Coriander',
        'Oil / Ghee',
      ],
      expiringIngredients: ['spinach'],
      appliances: ['Blender / Mixer', 'Gas Stove / Induction', 'Non-Stick Tawa'],
      steps: [
        'Finely chop palak, green chili, ginger, and coriander; stir them into your moong dal batter along with 1/4 tsp haldi, a pinch of hing (asafoetida), 1/4 tsp crushed ajwain, and salt to taste.',
        'Let the seasoned batter rest for 3–4 minutes and check consistency (add a splash of water if too thick to spread).',
        'Heat a non-stick tawa over medium heat and brush lightly with oil or ghee.',
        'Pour a ladleful of batter in the center and spread outward in a circular motion into a thin cheela.',
        'Drizzle a few drops of oil or ghee around the edges and cook for 2–3 minutes until golden and crisp underneath, flip, cook 1–2 minutes more, and serve hot.',
      ],
      accent: Color(0xFF15803D),
      icon: Icons.breakfast_dining_rounded,
    ),
    _RecipeCardData(
      id: 'r6',
      title: 'Lemon & Peanut Tadka Rice Toss',
      subtitle: 'Fragrant mustard-curry leaf tadka with crunchy peanuts & lemon',
      tag: 'Quick (< 20m)',
      prepMinutes: 12,
      calories: 350,
      ingredients: [
        'Cooked Rice',
        'Peanuts',
        'Mustard Seeds (Rai)',
        'Curry Leaves & Green Chili',
        'Haldi & Salt',
        'Fresh Lemon & Coriander',
      ],
      expiringIngredients: [],
      appliances: ['Gas Stove / Induction', 'Kadai / Wok'],
      steps: [
        'Fluff leftover cooked rice with a fork so grains separate without clumping; slit a green chili and cut a fresh lemon.',
        'Heat 1 tbsp oil or ghee in a kadai over medium heat and roast raw peanuts for 2 minutes until crisp.',
        'Add 1/2 tsp rai (mustard seeds), 8–10 curry leaves, slit green chili, and 1/4 tsp haldi; stir for 20–30 seconds until rai pops.',
        'Add the cooked rice and salt to taste, tossing gently on medium-low heat for 3–4 minutes until hot and evenly colored.',
        'Turn off the heat, squeeze fresh lemon juice over the rice, mix in chopped coriander, taste and adjust salt, and serve.',
      ],
      accent: Color(0xFFCA8A04),
      icon: Icons.rice_bowl_rounded,
    ),
    _RecipeCardData(
      id: 'r7',
      title: 'Warm Cinnamon Banana & Milk Oats',
      subtitle: 'Cozy spiced milk-oat bowl ready in 8 minutes',
      tag: 'Quick (< 20m)',
      prepMinutes: 8,
      calories: 260,
      ingredients: [
        'Banana',
        'Milk',
        'Oats',
        'Cinnamon & Cardamom',
        'Walnuts / Almonds',
      ],
      expiringIngredients: ['banana', 'milk'],
      appliances: ['Gas Stove / Induction', 'Saucepan'],
      steps: [
        'Mash half a ripe banana in a bowl, slice the rest for topping, and roughly chop walnuts.',
        'Pour milk into a saucepan over medium heat; add the mashed banana, oats, 1/4 tsp cinnamon, and a pinch of cardamom.',
        'Simmer gently for 4–5 minutes, stirring often so it does not stick or boil over, until creamy.',
        'Spoon into a bowl and top with banana slices and chopped walnuts before serving warm.',
      ],
      accent: Color(0xFFB45309),
      icon: Icons.local_cafe_rounded,
    ),
    _RecipeCardData(
      id: 'r8',
      title: 'Egg & Tomato Masala Bhurji',
      subtitle: 'Spiced Indian-style egg & tomato scramble with fresh herbs',
      tag: 'High Protein',
      prepMinutes: 14,
      calories: 340,
      ingredients: [
        'Eggs',
        'Tomato',
        'Onion & Green Chili',
        'Jeera, Haldi & Garam Masala',
        'Salt, Black Pepper & Coriander',
        'Oil / Butter',
      ],
      expiringIngredients: ['tomato'],
      appliances: ['Gas Stove / Induction', 'Skillet / Pan', 'Mixing Bowl'],
      steps: [
        'Finely chop onion, tomato, green chili, and fresh coriander; crack eggs into a bowl, add salt and black pepper, and whisk well.',
        'Heat 1 tbsp oil or butter in a skillet over medium heat; add 1/2 tsp jeera, then sauté chopped onion and green chili for 2 minutes.',
        'Add chopped tomato and 1/4 tsp haldi; cook for 2–3 minutes until tomatoes soften into a light masala.',
        'Lower heat to medium-low, pour in the whisked eggs, and fold gently with a spatula so soft curds form without drying out.',
        'Sprinkle a pinch of garam masala and fresh coriander just before it finishes setting, taste, and serve hot with roti or toast.',
      ],
      accent: Color(0xFFDC2626),
      icon: Icons.egg_alt_rounded,
    ),
  ];

  static const List<String> _filters = [
    'All',
    'AI Picks',
    'Expiring Soon',
    'Quick (< 20m)',
    'High Protein',
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _aiIngredientsController.dispose();
    _aiInputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final planned = prefs.getStringList(_prefsPlannedKey) ?? const [];
      final cooked = prefs.getStringList(_prefsCookedKey) ?? const [];
      final removed = prefs.getStringList(_prefsRemovedKey) ?? const [];
      if (!mounted) return;
      setState(() {
        _cookedIds
          ..clear()
          ..addAll(planned);
        _loggedCookedIds
          ..clear()
          ..addAll(cooked);
        _removedIds
          ..clear()
          ..addAll(removed);
      });
    } catch (_) {}
  }

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setStringList(_prefsPlannedKey, _cookedIds.toList()),
        prefs.setStringList(_prefsCookedKey, _loggedCookedIds.toList()),
        prefs.setStringList(_prefsRemovedKey, _removedIds.toList()),
      ]);
    } catch (_) {}
  }

  List<_RecipeCardData> get _allRecipes => [
        ..._aiRecipes,
        ..._builtInRecipes,
      ].where((r) => !_removedIds.contains(r.id)).toList();

  List<_RecipeCardData> get _visibleRecipes {
    final prioritySet =
        widget.priorityIngredients.map((e) => e.toLowerCase()).toSet();
    final query = _searchQuery.trim().toLowerCase();

    return _allRecipes.where((recipe) {
      final matchesFilter = switch (_selectedFilter) {
        'All' => true,
        'AI Picks' => recipe.isAiGenerated,
        'Expiring Soon' => recipe.expiringIngredients
            .any((item) => prioritySet.contains(item.toLowerCase())),
        'Quick (< 20m)' => recipe.prepMinutes < 20,
        'High Protein' => recipe.tag == 'High Protein',
        _ => true,
      };

      final matchesSearch = query.isEmpty ||
          recipe.title.toLowerCase().contains(query) ||
          recipe.subtitle.toLowerCase().contains(query) ||
          recipe.ingredients.any((i) => i.toLowerCase().contains(query)) ||
          recipe.appliances.any((a) => a.toLowerCase().contains(query));

      return matchesFilter && matchesSearch;
    }).toList();
  }

  String _formatIngredient(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return '';
    return clean[0].toUpperCase() + clean.substring(1).toLowerCase();
  }

  bool _looksSweet(List<String> items) {
    const sweetWords = [
      'sugar',
      'brown sugar',
      'jaggery',
      'vanilla',
      'chocolate',
      'cocoa',
      'honey',
      'maple',
      'flour',
      'maida',
      'cake',
      'cookie',
      'cream',
      'condensed milk',
      'banana',
      'mango',
      'berry',
      'berries',
      'cinnamon',
    ];
    final joined = items.join(' ').toLowerCase();
    return sweetWords.any((w) => joined.contains(w));
  }

  bool _containsEggOrMeat(String text) {
    final t = text.toLowerCase();
    return RegExp(
      r'\b(egg|eggs|anda|omelette|bhurji|chicken|mutton|lamb|beef|pork|fish|shrimp|prawn|meat)\b',
    ).hasMatch(t);
  }

  bool _hasIngredient(String corpus, String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.isEmpty) return true;
    final c = corpus.toLowerCase();
    if (c.contains(lower)) return true;

    final norm = _RecipeGuardrail.normalize(lower);
    final aliases = _RecipeGuardrail.aliasesFor(norm);
    final variants = <String>{
      lower,
      norm,
      ...aliases,
      lower.replaceAll('daal', 'dal'),
      lower.replaceAll('dal', 'daal'),
      lower.replaceAll('chilli', 'chili'),
      lower.replaceAll('chili', 'chilli'),
    };
    return variants.any((v) => v.isNotEmpty && c.contains(v));
  }

  _RecipeCardData? _findBestMatchFromAll(
    List<String> items, {
    Set<String> excludeIds = const {},
  }) {
    final candidates =
        _allRecipes.where((r) => !excludeIds.contains(r.id)).toList();
    if (candidates.isEmpty) return null;

    final lowerItems = items.map((e) => e.toLowerCase()).toList();
    final wantSweet = _looksSweet(lowerItems);
    final userAskedNonVeg = _containsEggOrMeat(lowerItems.join(' '));

    _RecipeCardData? best;
    var bestScore = 0;

    for (final recipe in candidates) {
      final corpus = [
        recipe.title,
        recipe.subtitle,
        ...recipe.ingredients,
        ...recipe.steps,
        ...recipe.expiringIngredients,
      ].join(' ').toLowerCase();

      if (!userAskedNonVeg &&
          _containsEggOrMeat([recipe.title, ...recipe.ingredients].join(' '))) {
        continue;
      }

      final missingRequired =
          lowerItems.any((item) => !_hasIngredient(corpus, item));
      if (missingRequired) {
        continue;
      }

      var score = 0;
      for (final item in lowerItems) {
        if (_hasIngredient(corpus, item)) score += 3;
        if (recipe.expiringIngredients
            .any((e) => e.toLowerCase().contains(item))) {
          score += 2;
        }
      }
      if (_looksSweet([recipe.title, ...recipe.ingredients]) == wantSweet) {
        score += 1;
      }

      if (score > bestScore) {
        bestScore = score;
        best = recipe;
      }
    }

    return bestScore >= 2 ? best : null;
  }

  _RecipeCardData _buildFromPayload(
    dynamic payload, {
    required List<String> items,
    required bool isSweet,
    String? matchedFromTitle,
  }) {
    return _RecipeCardData(
      id: matchedFromTitle != null
          ? 'match_${DateTime.now().microsecondsSinceEpoch}'
          : 'ai_${DateTime.now().microsecondsSinceEpoch}',
      title: payload.title,
      subtitle: payload.subtitle,
      tag: isSweet ? 'Quick (< 20m)' : 'Expiring Soon',
      prepMinutes: payload.prepMinutes,
      calories: payload.calories,
      ingredients: List<String>.from(payload.ingredients),
      expiringIngredients: items.map((e) => e.toLowerCase()).toList(),
      appliances: List<String>.from(payload.appliances),
      steps: List<String>.from(payload.steps),
      accent: isSweet ? const Color(0xFF9A3412) : const Color(0xFF0D9488),
      icon: isSweet ? Icons.cake_rounded : Icons.auto_awesome_rounded,
      isAiGenerated: true,
      isDynamicFallback: false,
      matchedFromTitle: matchedFromTitle,
    );
  }

  Future<void> _generateAiRecipe({
    List<String>? overrideItems,
    Set<String> excludeIds = const {},
  }) async {
    if (_isGeneratingAi) return;

    final rawInput = overrideItems != null
        ? overrideItems.join(', ')
        : _aiIngredientsController.text.trim();
    final parts = rawInput
        .split(RegExp(r'[,;\n]+'))
        .map(_formatIngredient)
        .where((s) => s.isNotEmpty)
        .toList();
    final items = parts.isNotEmpty
        ? parts
        : widget.priorityIngredients.map(_formatIngredient).toList();

    final isSweet = _looksSweet(items);
    final userAskedNonVeg = _containsEggOrMeat(items.join(' '));

    setState(() => _isGeneratingAi = true);
    HapticFeedback.mediumImpact();

    final existingMatch = _findBestMatchFromAll(items, excludeIds: excludeIds);
    _RecipeCardData generated;
    String? noticeMessage;

    if (existingMatch != null) {
      generated = _RecipeCardData(
        id: existingMatch.id,
        title: existingMatch.title,
        subtitle: existingMatch.subtitle,
        tag: existingMatch.tag,
        prepMinutes: existingMatch.prepMinutes,
        calories: existingMatch.calories,
        ingredients: existingMatch.ingredients,
        expiringIngredients: existingMatch.expiringIngredients,
        appliances: existingMatch.appliances,
        steps: existingMatch.steps,
        accent: existingMatch.accent,
        icon: existingMatch.icon,
        isAiGenerated: true,
        matchedFromTitle: existingMatch.title,
      );
      noticeMessage =
          'AI matched an existing recipe from All: ${existingMatch.title}';
    } else if (_geminiService.hasApiKey) {
      try {
        final payload = await _geminiService.generateRecipe(
          items: items,
          isSweet: isSweet,
        );
        var candidate =
            _buildFromPayload(payload, items: items, isSweet: isSweet);
        var violations = _RecipeGuardrail.validate(
          recipe: candidate,
          requiredIngredients: items,
        );
        final hasNonVeg = !userAskedNonVeg &&
            _containsEggOrMeat(
                [candidate.title, ...candidate.ingredients].join(' '));

        if (violations.isNotEmpty || hasNonVeg) {
          final retryPayload = await _geminiService.generateRecipe(
            items: [
              ...items,
              'STRICT RULE: Must use ${items.join(", ")} in title, ingredients, and steps. Do NOT use eggs or skillet.',
            ],
            isSweet: isSweet,
          );
          candidate =
              _buildFromPayload(retryPayload, items: items, isSweet: isSweet);
          violations = _RecipeGuardrail.validate(
            recipe: candidate,
            requiredIngredients: items,
          );
        }

        final retryHasNonVeg = !userAskedNonVeg &&
            _containsEggOrMeat(
                [candidate.title, ...candidate.ingredients].join(' '));

        if (violations.isEmpty && !retryHasNonVeg) {
          generated = candidate;
        } else {
          generated = _smartFallbackRecipe(items);
          noticeMessage =
              'Guardrail blocked ungrounded AI output; used ingredient fallback.';
        }
      } catch (_) {
        generated = _smartFallbackRecipe(items);
        noticeMessage =
            'Offline mode: Gemini request failed, used ingredient fallback.';
      }
    } else {
      generated = _smartFallbackRecipe(items);
      noticeMessage = 'Offline mode: no API key set, used ingredient fallback.';
    }

    if (!mounted) return;
    setState(() {
      _isGeneratingAi = false;
      _aiRecipes.removeWhere((r) => r.id == generated.id);
      _aiRecipes.insert(0, generated);
      _selectedFilter = 'All';
      if (overrideItems == null) {
        _aiIngredientsController.clear();
      }
    });

    if (noticeMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
              behavior: SnackBarBehavior.floating, content: Text(noticeMessage)),
        );
    }

    _openRecipeSheet(generated, sourceItems: items);
  }

  _RecipeCardData _smartFallbackRecipe(List<String> items) {
    final primary = items.first;
    final combo = items.length > 1 ? '$primary & ${items[1]}' : primary;
    final primaryNorm = _RecipeGuardrail.normalize(primary);
    final isDal = primaryNorm.contains('dal') || primaryNorm.contains('lentil');
    final isGrain = primaryNorm.contains('rice') ||
        primaryNorm.contains('oats') ||
        primaryNorm.contains('atta');

    if (_looksSweet(items)) {
      return _RecipeCardData(
        id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
        title: '$combo Warm Dessert Bowl',
        subtitle: 'Sweet baking/dessert idea (no savory tadka spices)',
        tag: 'Quick (< 20m)',
        prepMinutes: 20,
        calories: 380,
        ingredients: [
          ...items,
          if (!items.any((e) => e.toLowerCase().contains('butter'))) 'Butter',
          if (!items.any((e) => e.toLowerCase().contains('milk'))) 'Milk',
        ],
        expiringIngredients: items.map((e) => e.toLowerCase()).toList(),
        appliances: const ['Mixing Bowl', 'Saucepan / Oven'],
        steps: [
          'Prep ${items.join(', ')} and measure dry vs. wet ingredients separately.',
          'Cream softened butter with sugar/brown sugar until smooth, then fold in flavorings.',
          'Combine with remaining ingredients gently, then bake or warm until set.',
        ],
        accent: const Color(0xFF9A3412),
        icon: Icons.cake_rounded,
        isAiGenerated: true,
        isDynamicFallback: true,
      );
    }

    final title = isDal
        ? '$primary Tadka & Khichdi Bowl'
        : isGrain
            ? 'Homestyle $primary Masala Bowl'
            : 'Homestyle $combo Sabzi';

    return _RecipeCardData(
      id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      subtitle: 'Eggless homestyle recipe built directly from ${items.join(', ')}',
      tag: 'Expiring Soon',
      prepMinutes: 16,
      calories: 310,
      ingredients: [
        ...items,
        'Ghee / Oil',
        'Haldi & Jeera',
        'Salt & Coriander',
      ],
      expiringIngredients: items.map((e) => e.toLowerCase()).toList(),
      appliances: isDal
          ? const ['Pressure Cooker / Pot', 'Tadka Pan']
          : const ['Gas Stove / Induction', 'Kadai / Pan'],
      steps: [
        'Wash, chop, and measure ${items.join(', ')} before turning on the heat.',
        'Heat ghee or oil, splutter jeera and a pinch of hing, then add haldi so the tadka blooms.',
        if (isDal)
          'Add $primary with water and salt, pressure-cook or simmer until soft, then pour the tadka over and garnish.'
        else
          'Add $primary and cook until tender, adjusting salt and spices before garnishing with fresh coriander.',
      ],
      accent: const Color(0xFF0D9488),
      icon: Icons.auto_awesome_rounded,
      isAiGenerated: true,
      isDynamicFallback: true,
    );
  }

  void _removeRecipe(_RecipeCardData recipe, {bool closeSheet = false}) {
    final aiIndex = _aiRecipes.indexWhere((item) => item.id == recipe.id);
    final removedAiItem = aiIndex != -1 ? _aiRecipes[aiIndex] : null;
    final wasPlanned = _cookedIds.remove(recipe.id);
    final wasLogged = _loggedCookedIds.remove(recipe.id);

    HapticFeedback.mediumImpact();
    if (closeSheet) Navigator.of(context).pop();

    setState(() {
      if (removedAiItem != null) {
        _aiRecipes.removeAt(aiIndex);
      } else {
        _removedIds.add(recipe.id);
      }
    });
    _saveState();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Removed "${recipe.title}".'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() {
                if (removedAiItem != null) {
                  _aiRecipes.insert(
                      aiIndex.clamp(0, _aiRecipes.length), removedAiItem);
                } else {
                  _removedIds.remove(recipe.id);
                }
                if (wasPlanned) _cookedIds.add(recipe.id);
                if (wasLogged) _loggedCookedIds.add(recipe.id);
              });
              _saveState();
            },
          ),
        ),
      );
  }

  void _restoreAllRecipes() {
    HapticFeedback.lightImpact();
    setState(() => _removedIds.clear());
    _saveState();
  }

  void _surpriseMe() {
    final pool = _visibleRecipes.isNotEmpty ? _visibleRecipes : _allRecipes;
    if (pool.isEmpty) return;
    HapticFeedback.lightImpact();
    _openRecipeSheet(pool[Random().nextInt(pool.length)]);
  }

  Widget _buildIngredientProofBanner(
    _RecipeCardData recipe,
    List<String> requiredIngredients,
  ) {
    final corpus = [
      recipe.title,
      ...recipe.ingredients,
      ...recipe.steps,
    ].join(' ').toLowerCase();

    final results = requiredIngredients
        .map((item) => (item: item, ok: _hasIngredient(corpus, item)))
        .toList();
    final hasNonVegConflict =
        !_containsEggOrMeat(requiredIngredients.join(' ')) &&
            _containsEggOrMeat([recipe.title, ...recipe.ingredients].join(' '));
    final allOk = results.every((r) => r.ok) && !hasNonVegConflict;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: allOk ? Colors.green.shade50 : Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: allOk ? Colors.green.shade400 : Colors.amber.shade400,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            allOk
                ? 'Verified Main Ingredients Included'
                : hasNonVegConflict
                    ? 'Blocked Non-Veg / Egg Mismatch'
                    : 'Missing Required Ingredients',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: results
                .map(
                  (r) => Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${r.ok ? "✓" : "!"} ${r.item}'),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  void _openRecipeSheet(
    _RecipeCardData recipe, {
    List<String>? sourceItems,
  }) {
    final itemsForRetry = sourceItems ??
        (recipe.expiringIngredients.isNotEmpty
            ? recipe.expiringIngredients
            : widget.priorityIngredients);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isPlanned = _cookedIds.contains(recipe.id);
            final isLogged = _loggedCookedIds.contains(recipe.id);
            final checkedSteps =
                _checkedStepsByRecipe.putIfAbsent(recipe.id, () => <int>{});

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (context, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (recipe.isAiGenerated) ...[
                      _buildIngredientProofBanner(recipe, itemsForRetry),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: recipe.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            recipe.icon,
                            color: recipe.accent,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (recipe.isAiGenerated)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    recipe.matchedFromTitle != null
                                        ? 'AI MATCHED FROM ALL'
                                        : recipe.isDynamicFallback
                                            ? 'VERIFIED FALLBACK'
                                            : 'AI GENERATED',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: recipe.accent,
                                    ),
                                  ),
                                ),
                              Text(
                                recipe.title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${recipe.prepMinutes} mins • ${recipe.calories} kcal • ${checkedSteps.length}/${recipe.steps.length} steps done',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove recipe',
                          onPressed: () =>
                              _removeRecipe(recipe, closeSheet: true),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red.shade600,
                          ),
                        ),
                      ],
                    ),
                    if (recipe.isAiGenerated) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                _generateAiRecipe(
                                  overrideItems: itemsForRetry,
                                  excludeIds: {recipe.id},
                                );
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Regenerate'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                _aiIngredientsController.text =
                                    itemsForRetry.join(', ');
                                _aiInputFocusNode.requestFocus();
                              },
                              icon: const Icon(Icons.edit_rounded, size: 18),
                              label: const Text('Adjust Items'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    const Text(
                      'Appliances Used',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: recipe.appliances
                          .map(
                            (appliance) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: recipe.accent.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: recipe.accent.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.kitchen_rounded,
                                    size: 14,
                                    color: recipe.accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    appliance,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: recipe.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ingredients & Seasonings',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: recipe.ingredients
                          .map(
                            (item) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F7F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Interactive Cooking Checklist',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(recipe.steps.length, (index) {
                      final done = checkedSteps.contains(index);
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (done) {
                              checkedSteps.remove(index);
                            } else {
                              checkedSteps.add(index);
                            }
                          });
                          setModalState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                done
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                size: 22,
                                color: done
                                    ? Colors.green.shade700
                                    : recipe.accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${index + 1}. ${recipe.steps[index]}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.45,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: done
                                        ? Colors.grey.shade500
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: isPlanned
                                  ? Colors.green.shade700
                                  : recipe.accent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              setState(() {
                                if (isPlanned) {
                                  _cookedIds.remove(recipe.id);
                                } else {
                                  _cookedIds.add(recipe.id);
                                }
                              });
                              _saveState();
                              setModalState(() {});
                            },
                            icon: Icon(
                              isPlanned
                                  ? Icons.check_circle_rounded
                                  : Icons.restaurant_rounded,
                            ),
                            label: Text(
                              isPlanned ? 'Planned' : 'Add to Meal',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              foregroundColor: isLogged
                                  ? Colors.teal.shade800
                                  : Colors.black87,
                              side: BorderSide(
                                color: isLogged
                                    ? Colors.teal.shade400
                                    : Colors.grey.shade300,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              setState(() {
                                if (isLogged) {
                                  _loggedCookedIds.remove(recipe.id);
                                } else {
                                  _loggedCookedIds.add(recipe.id);
                                }
                              });
                              _saveState();
                              setModalState(() {});
                            },
                            icon: Icon(
                              isLogged
                                  ? Icons.task_alt_rounded
                                  : Icons.done_all_rounded,
                            ),
                            label: Text(
                              isLogged ? 'Cooked & Logged' : 'Mark Cooked',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade200),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: () =>
                            _removeRecipe(recipe, closeSheet: true),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Remove Recipe'),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipes = _visibleRecipes;
    final prioritySet =
        widget.priorityIngredients.map((e) => e.toLowerCase()).toSet();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7F5),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recipes',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21),
            ),
            Text(
              'ShelfLife AI • Smart Recipes & AI Chef',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          if (_removedIds.isNotEmpty)
            IconButton(
              tooltip: 'Restore removed built-in recipes',
              onPressed: _restoreAllRecipes,
              icon: const Icon(Icons.restore_rounded),
            ),
          IconButton(
            tooltip: 'Pick a random recipe',
            onPressed: _surpriseMe,
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F766E),
                  Color(0xFF2B9348),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cook Before It Spoils',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_cookedIds.length} planned • ${_loggedCookedIds.length} cooked',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Priority items: ${widget.priorityIngredients.join(", ")}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.94),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0F766E),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _surpriseMe,
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: const Text(
                    'Suggest a Recipe',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: Colors.teal.shade100),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.teal.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'AI Ingredient Chef',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Matches recipes in All first (or leave blank to use priority items)',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _aiIngredientsController,
                          focusNode: _aiInputFocusNode,
                          onSubmitted: (_) => _generateAiRecipe(),
                          decoration: InputDecoration(
                            hintText: 'e.g. spinach, tomato, banana',
                            filled: true,
                            fillColor: const Color(0xFFF8FAF9),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade200),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade200),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isGeneratingAi ? null : _generateAiRecipe,
                        icon: _isGeneratingAi
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.auto_awesome, size: 18),
                        label: Text(
                          _isGeneratingAi ? 'Thinking...' : 'Generate',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search recipes, ingredients, or appliances...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((filter) {
                final selected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(filter),
                    selected: selected,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (recipes.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  const Text(
                    'No recipes match your current filter, search, or removal state.',
                    textAlign: TextAlign.center,
                  ),
                  if (_removedIds.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _restoreAllRecipes,
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('Restore Removed Recipes'),
                    ),
                  ],
                ],
              ),
            )
          else
            ...recipes.map((recipe) {
              final isPlanned = _cookedIds.contains(recipe.id);
              final isLogged = _loggedCookedIds.contains(recipe.id);
              final matchedItems = recipe.expiringIngredients
                  .where((item) => prioritySet.contains(item.toLowerCase()))
                  .toList();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isPlanned
                        ? Colors.green.shade300
                        : Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _openRecipeSheet(recipe),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: recipe.accent.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                recipe.icon,
                                color: recipe.accent,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          recipe.title,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (recipe.isAiGenerated)
                                        Container(
                                          margin: const EdgeInsets.only(left: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: recipe.accent
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            recipe.matchedFromTitle != null
                                                ? 'AI Match'
                                                : 'AI',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: recipe.accent,
                                            ),
                                          ),
                                        ),
                                      if (isPlanned)
                                        Container(
                                          margin: const EdgeInsets.only(left: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            'Planned',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.green.shade800,
                                            ),
                                          ),
                                        ),
                                      if (isLogged)
                                        Container(
                                          margin: const EdgeInsets.only(left: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.teal
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            'Cooked',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.teal.shade800,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    recipe.subtitle,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Remove recipe',
                              onPressed: () => _removeRecipe(recipe),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.grey.shade500,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _RecipeBadge(
                              icon: Icons.schedule_rounded,
                              label: '${recipe.prepMinutes} min',
                            ),
                            _RecipeBadge(
                              icon: Icons.local_fire_department_rounded,
                              label: '${recipe.calories} kcal',
                            ),
                            _RecipeBadge(
                              icon: Icons.kitchen_rounded,
                              label: recipe.appliances.join(' • '),
                            ),
                            if (matchedItems.isNotEmpty)
                              _RecipeBadge(
                                icon: Icons.eco_rounded,
                                label: 'Uses ${matchedItems.join(", ")}',
                                accentColor: recipe.accent,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RecipeBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accentColor;

  const _RecipeBadge({
    required this.icon,
    required this.label,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? Colors.grey.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accentColor != null
            ? accentColor!.withValues(alpha: 0.1)
            : const Color(0xFFF5F8F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accentColor != null
              ? accentColor!.withValues(alpha: 0.35)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}