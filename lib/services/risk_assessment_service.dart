
import '../models/pantry_item.dart';
import 'risk_engine.dart';
import 'weather_service.dart';

class RiskAssessment {
  final PantryItem item;
  final int riskScore;
  final String riskLevel;
  final WeatherData weather;

  RiskAssessment({
    required this.item,
    required this.riskScore,
    required this.riskLevel,
    required this.weather,
  });
}

class RiskAssessmentService {
  static Future<RiskAssessment> assessPantryItem({
    required PantryItem item,
    required double latitude,
    required double longitude,
  }) async {
    // Fetch current outdoor weather information.
    final weather = await WeatherService.fetchWeather(
      latitude: latitude,
      longitude: longitude,
    );

    // Calculate risk using the team's existing expiry estimate.
    final score = RiskEngine.calculateRiskFromDaysLeft(
      item.daysLeft,
    );

    return RiskAssessment(
      item: item,
      riskScore: score,
      riskLevel: RiskEngine.getRiskLevel(score),
      weather: weather,
    );
  }
}
