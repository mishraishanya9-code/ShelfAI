class RecipeItem {
  final String name;
  final Map<String, double> ingredients;

  RecipeItem({
    required this.name,
    required this.ingredients,
  });
}

class RankedRecipe {
  final RecipeItem recipe;
  final double pScore;
  final double mUrgency;
  final double uUtility;
  final List<String> missingIngredients;

  RankedRecipe({
    required this.recipe,
    required this.pScore,
    required this.mUrgency,
    required this.uUtility,
    required this.missingIngredients,
  });
}