class CategoryWasteStat {
  final String category;
  final int savedCount;
  final int wastedCount;

  CategoryWasteStat({
    required this.category,
    required this.savedCount,
    required this.wastedCount,
  });

  double get saveRate {
    final total = savedCount + wastedCount;
    if (total == 0) return 0;
    return (savedCount / total) * 100;
  }
}

class WasteAnalyticsSummary {
  final int itemsSavedThisMonth;
  final int itemsExpiringSoon;
  final double estimatedMoneySaved;
  final double wasteReductionPercentage;
  final List<CategoryWasteStat> categoryBreakdown;
  final List<String> insights;

  WasteAnalyticsSummary({
    required this.itemsSavedThisMonth,
    required this.itemsExpiringSoon,
    required this.estimatedMoneySaved,
    required this.wasteReductionPercentage,
    required this.categoryBreakdown,
    required this.insights,
  });
}