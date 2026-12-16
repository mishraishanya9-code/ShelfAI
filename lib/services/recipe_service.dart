import '../models/recipe.dart';

class RecipeService {
  final List<Recipe> recipes = [
    Recipe(
      id: 1,
      name: 'Tomato Soup',
      ingredients: ['tomato', 'onion', 'garlic'],
      instructions: [
        'Wash and chop tomatoes.',
        'Heat oil in a pan.',
        'Add onion and garlic.',
        'Add tomatoes and cook.',
        'Blend and serve.'
      ],
      cookingTime: 20,
      category: 'Soup',
    ),
    Recipe(
      id: 2,
      name: 'Spinach Rice',
      ingredients: ['spinach', 'rice', 'onion'],
      instructions: [
        'Wash the spinach.',
        'Cook rice.',
        'Saute onion.',
        'Add spinach.',
        'Mix with cooked rice.'
      ],
      cookingTime: 25,
      category: 'Main Course',
    ),
    Recipe(
      id: 3,
      name: 'Banana Smoothie',
      ingredients: ['banana', 'milk'],
      instructions: [
        'Peel bananas.',
        'Add banana and milk to blender.',
        'Blend until smooth.',
        'Serve chilled.'
      ],
      cookingTime: 5,
      category: 'Drink',
    ),
    Recipe(
      id: 4,
      name: 'Vegetable Pulao',
      ingredients: ['rice', 'carrot', 'peas', 'onion'],
      instructions: [
        'Wash rice.',
        'Chop vegetables.',
        'Saute vegetables.',
        'Add rice and water.',
        'Cook until ready.'
      ],
      cookingTime: 30,
      category: 'Main Course',
    ),
    Recipe(
      id: 5,
      name: 'Tomato Pasta',
      ingredients: ['tomato', 'pasta', 'garlic'],
      instructions: [
        'Boil pasta.',
        'Prepare tomato sauce.',
        'Add garlic.',
        'Mix pasta with sauce.'
      ],
      cookingTime: 20,
      category: 'Main Course',
    ),
    Recipe(
      id: 6,
      name: 'Banana Pancakes',
      ingredients: ['banana', 'milk', 'flour'],
      instructions: [
        'Mash bananas.',
        'Mix with milk and flour.',
        'Prepare batter.',
        'Cook pancakes on a pan.'
      ],
      cookingTime: 15,
      category: 'Breakfast',
    ),
    Recipe(
      id: 7,
      name: 'Vegetable Sandwich',
      ingredients: ['bread', 'tomato', 'cucumber'],
      instructions: [
        'Wash vegetables.',
        'Slice vegetables.',
        'Place inside bread.',
        'Toast and serve.'
      ],
      cookingTime: 10,
      category: 'Breakfast',
    ),
    Recipe(
      id: 8,
      name: 'Spinach Dal',
      ingredients: ['spinach', 'dal', 'onion'],
      instructions: [
        'Wash dal and spinach.',
        'Cook dal.',
        'Add spinach.',
        'Prepare onion seasoning.',
        'Mix and serve.'
      ],
      cookingTime: 30,
      category: 'Main Course',
    ),
    Recipe(
      id: 9,
      name: 'Mixed Vegetable Curry',
      ingredients: ['potato', 'carrot', 'peas'],
      instructions: [
        'Chop vegetables.',
        'Heat oil.',
        'Add spices.',
        'Add vegetables.',
        'Cook until tender.'
      ],
      cookingTime: 25,
      category: 'Main Course',
    ),
    Recipe(
      id: 10,
      name: 'Aloo Paratha',
      ingredients: ['potato', 'flour', 'onion'],
      instructions: [
        'Boil potatoes.',
        'Mash potatoes.',
        'Mix with onion and spices.',
        'Prepare dough.',
        'Stuff and cook parathas.'
      ],
      cookingTime: 25,
      category: 'Breakfast',
    ),
  ];

  List<Recipe> getAllRecipes() {
    return recipes;
  }
}