import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  });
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
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final Set<String> _cookedIds = {};
  final Set<String> _removedIds = {};
  final List<_RecipeCardData> _aiRecipes = [];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _aiIngredientsController = TextEditingController();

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
  void dispose() {
    _searchController.dispose();
    _aiIngredientsController.dispose();
    super.dispose();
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

  _RecipeCardData _synthesizeAiRecipe(String rawInput) {
    final parts = rawInput
        .split(RegExp(r'[,;\n]+'))
        .map(_formatIngredient)
        .where((s) => s.isNotEmpty)
        .toList();

    final items = parts.isNotEmpty
        ? parts
        : widget.priorityIngredients.map(_formatIngredient).toList();

    final primary = items.first;
    final secondary = items.length > 1 ? items[1] : 'Ginger-Garlic & Herbs';
    final comboLabel = items.length > 1 ? '$primary & $secondary' : primary;

    final styles = [
      (
        suffix: 'Tadka Skillet Toss',
        subtitle:
            'AI-crafted recipe with jeera-spice tempering built around $comboLabel',
        tag: 'Quick (< 20m)',
        mins: 15,
        kcal: 310,
        accent: const Color(0xFF0D9488),
        icon: Icons.auto_awesome_rounded,
        appliances: const ['Gas Stove / Induction', 'Kadai / Skillet'],
        steps: [
          'Wash and prep ${items.take(3).join(", ")}, and set out your spices and salt before heating the pan.',
          'Warm 1 tbsp oil or ghee in a kadai or skillet over medium heat; add 1/2 tsp jeera (cumin) and let it splutter for 20 seconds.',
          'Add minced garlic or ginger along with 1/4 tsp haldi and a pinch of chili powder; stir for 15 seconds so the seasoning blooms.',
          'Add $primary first and cook for 3–4 minutes, then fold in $secondary and season with salt to taste.',
          'Toss for 2–3 minutes until evenly coated and hot, finish with fresh herbs or a squeeze of lemon, taste, and serve.',
        ],
      ),
      (
        suffix: 'Spiced Protein Bowl',
        subtitle: 'AI balanced bowl combining $comboLabel with warm spices',
        tag: 'High Protein',
        mins: 18,
        kcal: 390,
        accent: const Color(0xFF2563EB),
        icon: Icons.bolt_rounded,
        appliances: const ['Gas Stove / Induction', 'Saucepan / Skillet'],
        steps: [
          'Prep ${items.take(3).join(", ")} into uniform pieces so they cook at an even pace.',
          'Heat 1 tsp oil or ghee in a saucepan or skillet on medium heat and toast cumin or coriander powder for 20 seconds.',
          'Add $primary and cook until tender, then stir in $secondary and a splash of water; simmer gently for 3–5 minutes.',
          'Season with salt, black pepper, and a pinch of garam masala, transfer to a bowl, and garnish with herbs.',
        ],
      ),
      (
        suffix: 'Zero-Waste Masala Medley',
        subtitle:
            'AI rescue recipe with full seasoning to put $comboLabel to work now',
        tag: 'Expiring Soon',
        mins: 14,
        kcal: 285,
        accent: const Color(0xFFEA580C),
        icon: Icons.recycling_rounded,
        appliances: const ['Gas Stove / Induction', 'Kadai / Pan'],
        steps: [
          'Sort and prep $primary and $secondary first so high-priority ingredients are used right away.',
          'Heat oil or ghee in a kadai over medium heat; add mustard/cumin seeds and curry leaves or herbs until fragrant.',
          'Add $primary and $secondary with salt, haldi, and mild chili; cook for 4–6 minutes, stirring occasionally, until tender.',
          'Finish off heat with lemon juice or fresh coriander, check seasoning, and serve warm.',
        ],
      ),
    ];

    final chosen = styles[Random().nextInt(styles.length)];
    final allIngredients = [
      ...items,
      'Oil / Ghee',
      'Jeera, Haldi & Garam Masala',
      'Salt, Pepper & Fresh Herbs',
    ];

    return _RecipeCardData(
      id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
      title: 'AI $comboLabel ${chosen.suffix}',
      subtitle: chosen.subtitle,
      tag: chosen.tag,
      prepMinutes: chosen.mins,
      calories: chosen.kcal,
      ingredients: allIngredients,
      expiringIngredients: items.map((e) => e.toLowerCase()).toList(),
      appliances: chosen.appliances,
      steps: chosen.steps,
      accent: chosen.accent,
      icon: chosen.icon,
      isAiGenerated: true,
    );
  }

  void _generateAiRecipe() {
    final generated = _synthesizeAiRecipe(_aiIngredientsController.text);
    HapticFeedback.mediumImpact();
    setState(() {
      _aiRecipes.insert(0, generated);
      _selectedFilter = 'All';
      _aiIngredientsController.clear();
    });
    _openRecipeSheet(generated);
  }

  void _removeRecipe(_RecipeCardData recipe, {bool closeSheet = false}) {
    final aiIndex = _aiRecipes.indexWhere((item) => item.id == recipe.id);
    final removedAiItem = aiIndex != -1 ? _aiRecipes[aiIndex] : null;

    HapticFeedback.mediumImpact();
    if (closeSheet) {
      Navigator.of(context).pop();
    }

    setState(() {
      _cookedIds.remove(recipe.id);
      if (removedAiItem != null) {
        _aiRecipes.removeAt(aiIndex);
      } else {
        _removedIds.add(recipe.id);
      }
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text('Removed "${recipe.title}".'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() {
                if (removedAiItem != null) {
                  final restoreAt = aiIndex.clamp(0, _aiRecipes.length);
                  _aiRecipes.insert(restoreAt, removedAiItem);
                } else {
                  _removedIds.remove(recipe.id);
                }
              });
            },
          ),
        ),
      );
  }

  void _restoreAllRecipes() {
    HapticFeedback.lightImpact();
    setState(() {
      _removedIds.clear();
    });
  }

  void _surpriseMe() {
    final pool = _visibleRecipes.isNotEmpty ? _visibleRecipes : _allRecipes;
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: const Text('No recipes available right now.'),
          ),
        );
      return;
    }
    final pick = pool[Random().nextInt(pool.length)];
    HapticFeedback.lightImpact();
    _openRecipeSheet(pick);
  }

  void _openRecipeSheet(_RecipeCardData recipe) {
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
            final isCooked = _cookedIds.contains(recipe.id);
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.8,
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
                                    'AI GENERATED',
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
                                '${recipe.prepMinutes} mins • ${recipe.calories} kcal',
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
                      'Full Cooking & Seasoning Instructions',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(
                      recipe.steps.length,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: recipe.accent.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: recipe.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                recipe.steps[index],
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor:
                              isCooked ? Colors.green.shade700 : recipe.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          setState(() {
                            if (isCooked) {
                              _cookedIds.remove(recipe.id);
                            } else {
                              _cookedIds.add(recipe.id);
                            }
                          });
                          setModalState(() {});
                        },
                        icon: Icon(
                          isCooked
                              ? Icons.check_circle_rounded
                              : Icons.restaurant_rounded,
                        ),
                        label: Text(
                          isCooked
                              ? 'Planned for Today'
                              : 'Add to Today\'s Meal',
                        ),
                      ),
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
              'ShelfLife AI • Smart Recipes & Pantry Chef',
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
                        '${_cookedIds.length} planned',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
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
                    'Type leftover items (or leave blank to use priority items)',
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
                          onSubmitted: (_) => _generateAiRecipe(),
                          decoration: InputDecoration(
                            hintText: 'e.g. potato, curd, peas',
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
                        onPressed: _generateAiRecipe,
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('Generate'),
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
              final isCooked = _cookedIds.contains(recipe.id);
              final matchedItems = recipe.expiringIngredients
                  .where((item) => prioritySet.contains(item.toLowerCase()))
                  .toList();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isCooked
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
                                            'AI',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: recipe.accent,
                                            ),
                                          ),
                                        ),
                                      if (isCooked)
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