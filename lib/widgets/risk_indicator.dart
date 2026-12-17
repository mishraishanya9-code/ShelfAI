
import 'package:flutter/material.dart';
import '../services/risk_engine.dart';

class RiskIndicator extends StatelessWidget {
  final int score;

  const RiskIndicator({
    super.key,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final riskLevel = RiskEngine.getRiskLevel(score);

    Color riskColor;

    if (score < 35) {
      riskColor = Colors.green;
    } else if (score < 70) {
      riskColor = Colors.orange;
    } else {
      riskColor = Colors.red;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: riskColor,
              size: 35,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  riskLevel,
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('Risk Score: $score/100'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
