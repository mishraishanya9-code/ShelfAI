import 'package:flutter/material.dart';
import '../services/recipe_service.dart';
import '../services/recipe_recommendation_service.dart';
import 'recipe_details_screen.dart';

class RecipesScreen extends StatelessWidget {
  RecipesScreen({super.key});

  final RecipeService recipeService = RecipeService();
  final RecipeRecommendationService recommendationService =
      RecipeRecommendationService();

  final List<String> availableIngredients = [
    'tomato',
    'onion',
    'garlic',
    'spinach',
    'rice',
    'banana',
    'milk',
  ];

  final Map<String, int> riskScores = {
    'tomato': 80,
    'spinach': 90,
    'banana': 50,
    'milk': 60,
  };

  @override
  Widget build(BuildContext context) {
    final recommendations = recommendationService.recommendRecipes(
      recipes: recipeService.getAllRecipes(),
      availableIngredients: availableIngredients,
      riskScores: riskScores,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Suggestions'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: recommendations.length,
        itemBuilder: (context, index) {
          final item = recommendations[index];
          final recipe = item['recipe'];
          final matchPct =
              (item['matchPercentage'] as double).toStringAsFixed(0);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(recipe.name),
              subtitle: Text(
                '$matchPct% ingredients available • ${recipe.cookingTime} min',
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RecipeDetailsScreen(recipe: recipe),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}