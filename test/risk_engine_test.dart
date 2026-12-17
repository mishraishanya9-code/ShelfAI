
import 'package:flutter_test/flutter_test.dart';
import 'package:shelflife_meal_planner_dev/services/risk_engine.dart';

void main() {
  group('RiskEngine Tests', () {

    test('New item should have 0 risk', () {
      final score = RiskEngine.calculateRisk(
        shelfLife: 7,
        elapsedDays: 0,
      );

      expect(score, 0);
    });

    test('Item halfway through shelf life should have 50 risk', () {
      final score = RiskEngine.calculateRisk(
        shelfLife: 10,
        elapsedDays: 5,
      );

      expect(score, 50);
    });

    test('Expired item should have 100 risk', () {
      final score = RiskEngine.calculateRisk(
        shelfLife: 7,
        elapsedDays: 10,
      );

      expect(score, 100);
    });

    test('Weather adjustment should increase risk', () {
      final score = RiskEngine.calculateRisk(
        shelfLife: 10,
        elapsedDays: 5,
        weatherAdjustment: 10,
      );

      expect(score, 60);
    });

    test('Invalid shelf life should return 100 risk', () {
      final score = RiskEngine.calculateRisk(
        shelfLife: 0,
        elapsedDays: 5,
      );

      expect(score, 100);
    });

    test('Risk level should be Low Risk for score 20', () {
      expect(RiskEngine.getRiskLevel(20), 'Low Risk');
    });

    test('Risk level should be Medium Risk for score 50', () {
      expect(RiskEngine.getRiskLevel(50), 'Medium Risk');
    });

    test('Risk level should be High Risk for score 80', () {
      expect(RiskEngine.getRiskLevel(80), 'High Risk');
    });
  });
}
