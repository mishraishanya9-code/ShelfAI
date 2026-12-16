import '../models/recipe.dart';

class RecipeRecommendationService {
  List recommendRecipes({
    required List<Recipe> recipes,
    required List<String> availableIngredients,
    required Map<String, int> riskScores,
  }) {
    final available =
        availableIngredients.map((e) => e.toLowerCase()).toSet();

    final results = [];

    for (final recipe in recipes) {
      final matching = recipe.ingredients
          .where((ingredient) => available.contains(ingredient.toLowerCase()))
          .toList();

      final missing = recipe.ingredients
          .where((ingredient) => !available.contains(ingredient.toLowerCase()))
          .toList();

      final matchPercentage =
          matching.length / recipe.ingredients.length * 100;

      double urgency = 0;

      if (matching.isNotEmpty) {
        urgency = matching
            .map((ingredient) => riskScores[ingredient.toLowerCase()] ?? 0)
            .reduce((a, b) => a > b ? a : b)
            .toDouble();
      }

      final priority = (0.6 * matchPercentage) + (0.4 * urgency);

      results.add({
        'recipe': recipe,
        'matching': matching,
        'missing': missing,
        'matchPercentage': matchPercentage,
        'urgency': urgency,
        'priority': priority,
      });
    }

    results.sort((a, b) =>
        (b['priority'] as double).compareTo(a['priority'] as double));

    return results;
  }
}