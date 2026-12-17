
class RiskEngine {
  // Calculate risk using shelf life and elapsed days.
  static int calculateRisk({
    required int shelfLife,
    required int elapsedDays,
    int weatherAdjustment = 0,
  }) {
    if (shelfLife <= 0) return 100;

    double score = (elapsedDays / shelfLife) * 100;

    score += weatherAdjustment;

    return score.round().clamp(0, 100);
  }

  // Determine the risk category.
  static String getRiskLevel(int score) {
    if (score < 35) {
      return 'Low Risk';
    } else if (score < 70) {
      return 'Medium Risk';
    } else {
      return 'High Risk';
    }
  }

  // Calculate risk directly from inventory item details.
  static int calculateInventoryRisk({
    required String foodName,
    required int shelfLife,
    required int elapsedDays,
    int weatherAdjustment = 0,
  }) {
    if (foodName.trim().isEmpty) {
      throw ArgumentError('Food name cannot be empty');
    }

    return calculateRisk(
      shelfLife: shelfLife,
      elapsedDays: elapsedDays,
      weatherAdjustment: weatherAdjustment,
    );
  }
}
