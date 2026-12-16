import 'package:flutter/material.dart';
import '../models/recipe.dart';

class RecipeDetailsScreen extends StatelessWidget {
  final Recipe recipe;

  const RecipeDetailsScreen({
    super.key,
    required this.recipe,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            recipe.name,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text('Cooking time: ${recipe.cookingTime} minutes'),
          const SizedBox(height: 20),
          const Text(
            'Ingredients',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...recipe.ingredients.map(
            (ingredient) => ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(ingredient),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Preparation Instructions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...recipe.instructions.asMap().entries.map(
            (entry) => ListTile(
              leading: CircleAvatar(
                child: Text('${entry.key + 1}'),
              ),
              title: Text(entry.value),
            ),
          ),
        ],
      ),
    );
  }
}