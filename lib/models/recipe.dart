class Recipe {
  final int id;
  final String name;
  final List<String> ingredients;
  final List<String> instructions;
  final int cookingTime;
  final String category;
  final String? imagePath;

  Recipe({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.instructions,
    required this.cookingTime,
    required this.category,
    this.imagePath,
  });
}