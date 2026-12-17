import '../models/waste_analytics.dart';

class AnalyticsService {
  WasteAnalyticsSummary getMonthlySummary({
    required Map<String, int> riskScores,
  }) {
    final expiringSoonCount =
        riskScores.values.where((score) => score >= 70).length;

    final categories = [
      CategoryWasteStat(category: 'Vegetables', savedCount: 14, wastedCount: 2),
      CategoryWasteStat(category: 'Dairy', savedCount: 8, wastedCount: 2),
      CategoryWasteStat(category: 'Fruits', savedCount: 10, wastedCount: 3),
      CategoryWasteStat(category: 'Grains & Staples', savedCount: 12, wastedCount: 0),
    ];

    final totalSaved =
        categories.fold<int>(0, (sum, item) => sum + item.savedCount);
    final totalWasted =
        categories.fold<int>(0, (sum, item) => sum + item.wastedCount);
    final totalItems = totalSaved + totalWasted;

    final reductionPct =
        totalItems == 0 ? 0.0 : (totalSaved / totalItems) * 100;

    return WasteAnalyticsSummary(
      itemsSavedThisMonth: totalSaved,
      itemsExpiringSoon: expiringSoonCount,
      estimatedMoneySaved: totalSaved * 45.0,
      wasteReductionPercentage: reductionPct,
      categoryBreakdown: categories,
      insights: [
        'Leafy vegetables had the highest expiry risk this week—prioritize spinach and tomatoes first.',
        'Using the Reverse Meal Planner saved $totalSaved items from expiring this month.',
        if (expiringSoonCount > 0)
          '$expiringSoonCount ingredient(s) currently have a risk score above 70%.'
        else
          'No critical high-risk items right now—inventory is well balanced.',
      ],
    );
  }
}