
class RiskEngine {
  // Existing shelf-life based calculation.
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

  // Existing risk category calculation.
  static String getRiskLevel(int score) {
    if (score < 35) {
      return 'Low Risk';
    } else if (score < 70) {
      return 'Medium Risk';
    } else {
      return 'High Risk';
    }
  }

  // Calculate risk using the team's existing daysLeft values.
  static int calculateRiskFromDaysLeft(int daysLeft) {
    if (daysLeft <= 0) return 100;
    if (daysLeft == 1) return 85;
    if (daysLeft == 2) return 70;
    if (daysLeft == 3) return 50;
    if (daysLeft <= 7) return 25;
    return 10;
  }

  // Existing inventory helper retained for compatibility.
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
