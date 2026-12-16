import '../models/pantry_item.dart';
import '../models/recipe_model.dart';

class MealPlannerService {
  double getItemUrgency(int daysLeft) {
    if (daysLeft <= 0) return 1.00;
    if (daysLeft == 1) return 0.85;
    if (daysLeft == 2) return 0.70;
    if (daysLeft == 3) return 0.50;
    if (daysLeft <= 7) return 0.25;
    return 0.10;
  }

  List<RankedRecipe> recommendRecipes({
    required List<PantryItem> pantry,
    required List<RecipeItem> recipes,
  }) {
    final Map<String, PantryItem> pantryByKey = {
      for (final item in pantry) item.name.trim().toLowerCase(): item,
    };

    final List<RankedRecipe> ranked = [];

    for (final recipe in recipes) {
      if (recipe.ingredients.isEmpty) continue;

      int availableCount = 0;
      double urgencySum = 0.0;
      int urgencyCount = 0;
      final List<String> missing = [];

      recipe.ingredients.forEach((ingName, reqGrams) {
        final key = ingName.trim().toLowerCase();
        final match = pantryByKey[key];

        if (match != null && match.qtyGrams >= reqGrams && match.qtyGrams > 0) {
          availableCount++;
          urgencySum += getItemUrgency(match.daysLeft);
          urgencyCount++;
        } else {
          missing.add(ingName);
        }
      });

      final int totalRequired = recipe.ingredients.length;
      final double uUtility = availableCount / totalRequired;
      final double mUrgency =
          urgencyCount > 0 ? (urgencySum / urgencyCount) : 0.0;
      final double pScore = (0.6 * mUrgency) + (0.4 * uUtility);

      ranked.add(
        RankedRecipe(
          recipe: recipe,
          pScore: pScore,
          mUrgency: mUrgency,
          uUtility: uUtility,
          missingIngredients: missing,
        ),
      );
    }

    ranked.sort((a, b) => b.pScore.compareTo(a.pScore));
    return ranked;
  }

  double cookRecipeAndLogWaste({
    required List<PantryItem> pantry,
    required RecipeItem recipe,
  }) {
    double wasteSavedGrams = 0.0;

    for (int i = 0; i < pantry.length; i++) {
      final item = pantry[i];
      final key = item.name.trim().toLowerCase();

      final matchedEntry = recipe.ingredients.entries.firstWhere(
        (e) => e.key.trim().toLowerCase() == key,
        orElse: () => const MapEntry('', 0.0),
      );

      if (matchedEntry.key.isNotEmpty && matchedEntry.value > 0) {
        final double usedGrams =
            item.qtyGrams < matchedEntry.value ? item.qtyGrams : matchedEntry.value;
        final double remainingGrams =
            (item.qtyGrams - usedGrams).clamp(0.0, double.infinity);

        if (item.daysLeft <= 3) {
          wasteSavedGrams += usedGrams;
        }

        pantry[i] = item.copyWith(qtyGrams: remainingGrams);
      }
    }

    return wasteSavedGrams;
  }
}