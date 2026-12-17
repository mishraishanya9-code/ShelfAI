
import 'risk_engine.dart';
import 'weather_service.dart';

class RiskAssessment {
  final String foodName;
  final int riskScore;
  final String riskLevel;
  final WeatherData weather;

  RiskAssessment({
    required this.foodName,
    required this.riskScore,
    required this.riskLevel,
    required this.weather,
  });
}

class RiskAssessmentService {
  static Future<RiskAssessment> assessInventoryItem({
    required String foodName,
    required int shelfLife,
    required int elapsedDays,
    required double latitude,
    required double longitude,
  }) async {
    // Step 1: Fetch current outdoor weather.
    final weather = await WeatherService.fetchWeather(
      latitude: latitude,
      longitude: longitude,
    );

    // Step 2: Calculate the baseline inventory risk.
    final score = RiskEngine.calculateInventoryRisk(
      foodName: foodName,
      shelfLife: shelfLife,
      elapsedDays: elapsedDays,
    );

    // Step 3: Determine the risk category.
    final level = RiskEngine.getRiskLevel(score);

    // Step 4: Return the complete assessment.
    return RiskAssessment(
      foodName: foodName,
      riskScore: score,
      riskLevel: level,
      weather: weather,
    );
  }
}
