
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


  group('Risk calculation using daysLeft', () {
    test('10 days left should give low risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(10), 10);
    });

    test('5 days left should give low risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(5), 25);
    });

    test('3 days left should give medium risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(3), 50);
    });

    test('2 days left should give high risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(2), 70);
    });

    test('1 day left should give high risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(1), 85);
    });

    test('Expired item should give maximum risk', () {
      expect(RiskEngine.calculateRiskFromDaysLeft(0), 100);
    });
  });
}