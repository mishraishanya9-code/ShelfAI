import 'dart:convert';

import 'package:http/http.dart' as http;

class GeneratedRecipePayload {
  final String title;
  final String subtitle;
  final int prepMinutes;
  final int calories;
  final List<String> appliances;
  final List<String> ingredients;
  final List<String> steps;

  const GeneratedRecipePayload({
    required this.title,
    required this.subtitle,
    required this.prepMinutes,
    required this.calories,
    required this.appliances,
    required this.ingredients,
    required this.steps,
  });
}

class RecipeGapResult {
  final String recipe;
  final List<String> have;
  final List<String> missing;
  final List<String> substitutions;

  const RecipeGapResult({
    required this.recipe,
    required this.have,
    required this.missing,
    required this.substitutions,
  });
}

class GeminiRecipeService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-2.5-flash';

  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  Future<GeneratedRecipePayload> generateRecipe({
    required List<String> items,
    required bool isSweet,
  }) async {
    if (!hasApiKey) {
      throw StateError('Missing GEMINI_API_KEY');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final prompt = '''
Create ONE realistic, delicious recipe using these ingredients: ${items.join(', ')}.
Respect culinary rules strictly:
- NEVER add cumin/jeera, turmeric/haldi, garlic, or chili to desserts, pastries, or sweet baking.
- If items are Indian/savory, keep seasoning authentic and practical for home cooking.
Return ONLY valid JSON:
{
  "title": "Dish name",
  "subtitle": "Short 1-line description",
  "prepMinutes": 20,
  "calories": 320,
  "appliances": ["${isSweet ? 'Mixing Bowl' : 'Gas Stove / Induction'}"],
  "ingredients": ["item 1", "item 2"],
  "steps": ["Step 1", "Step 2"]
}
''';

    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {'responseMimeType': 'application/json'},
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Gemini error ${res.statusCode}');
    }

    final data = _extractJsonObject(res.body);
    final title = (data['title'] as String?)?.trim() ?? '';
    final ingredients = _stringList(data['ingredients']);
    final steps = _stringList(data['steps']);

    if (title.isEmpty || ingredients.isEmpty || steps.isEmpty) {
      throw const FormatException('Incomplete recipe JSON from Gemini');
    }

    return GeneratedRecipePayload(
      title: title,
      subtitle: (data['subtitle'] as String?)?.trim().isNotEmpty == true
          ? (data['subtitle'] as String).trim()
          : 'AI-tailored recipe',
      prepMinutes: ((data['prepMinutes'] as num?)?.toInt() ?? 20).clamp(5, 180),
      calories: ((data['calories'] as num?)?.toInt() ?? 320).clamp(50, 1500),
      appliances: _stringList(
        data['appliances'],
        fallback: const ['Gas Stove / Induction'],
      ),
      ingredients: ingredients,
      steps: steps,
    );
  }

  Future<RecipeGapResult> checkRecipeGap({
    required String recipeName,
    required List<String> pantryItems,
  }) async {
    if (!hasApiKey) {
      throw StateError('Missing GEMINI_API_KEY');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final prompt = '''
You are a kitchen assistant for an Indian household app called ShelfLife AI.
The user wants to cook: "$recipeName".
Their current pantry has: ${pantryItems.join(', ')}.

Compare the essential ingredients needed for "$recipeName" against the pantry.
Return ONLY valid JSON:
{
  "recipe": "Cleaned dish name",
  "have": ["ingredient 1"],
  "missing": ["ingredient 2"],
  "substitutions": ["Short swap tip"]
}
''';

    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {'responseMimeType': 'application/json'},
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Gemini error ${res.statusCode}');
    }

    final data = _extractJsonObject(res.body);
    return RecipeGapResult(
      recipe: (data['recipe'] as String?)?.trim().isNotEmpty == true
          ? (data['recipe'] as String).trim()
          : recipeName,
      have: _stringList(data['have']),
      missing: _stringList(data['missing']),
      substitutions: _stringList(data['substitutions']),
    );
  }

  Map<String, dynamic> _extractJsonObject(String body) {
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw const FormatException('No candidates returned by Gemini');
    }
    final content = candidates.first['content'] as Map<String, dynamic>;
    final parts = content['parts'] as List<dynamic>;
    final rawText = (parts.first['text'] as String).trim();
    final cleaned = rawText
        .replaceFirst(RegExp(r'^```json\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '');
    return jsonDecode(cleaned) as Map<String, dynamic>;
  }

  List<String> _stringList(
    Object? value, {
    List<String> fallback = const [],
  }) {
    if (value is! List) return fallback;
    final list = value
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return list.isEmpty ? fallback : list;
  }
}