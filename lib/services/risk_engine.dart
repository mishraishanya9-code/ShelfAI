class RiskEngine {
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

  static String getRiskLevel(int score) {
    if (score < 35) {
      return 'Low Risk';
    } else if (score < 70) {
      return 'Medium Risk';
    } else {
      return 'High Risk';
    }
  }
}