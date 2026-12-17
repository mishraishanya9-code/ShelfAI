
import 'package:material_ui/material_ui.dart';
import '../services/risk_engine.dart';

class RiskIndicator extends StatelessWidget {
  final int score;

  const RiskIndicator({
    super.key,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final safeScore = score.clamp(0, 100);
    final riskLevel = RiskEngine.getRiskLevel(safeScore);

    Color riskColor;

    if (safeScore < 35) {
      riskColor = Colors.green;
    } else if (safeScore < 70) {
      riskColor = Colors.orange;
    } else {
      riskColor = Colors.red;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: riskColor,
                  size: 35,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    riskLevel,
                    style: TextStyle(
                      color: riskColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$safeScore/100',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            LinearProgressIndicator(
              value: safeScore / 100,
              minHeight: 10,
              backgroundColor: Colors.grey.shade300,
              color: riskColor,
              borderRadius: BorderRadius.circular(10),
            ),

            const SizedBox(height: 8),

            Text(
              'Risk Score: $safeScore%',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
