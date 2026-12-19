import 'package:flutter/material.dart';

import '../models/pantry_item.dart';
import '../services/risk_assessment_service.dart';
import '../widgets/risk_indicator.dart';

class RiskAssessmentScreen extends StatefulWidget {
  const RiskAssessmentScreen({super.key});

  @override
  State<RiskAssessmentScreen> createState() => _RiskAssessmentScreenState();
}

class _RiskAssessmentScreenState extends State<RiskAssessmentScreen> {
  final List<PantryItem> items = [
    PantryItem(name: 'Tomato', qtyGrams: 500, daysLeft: 5),
    PantryItem(name: 'Milk', qtyGrams: 1000, daysLeft: 3),
    PantryItem(name: 'Spinach', qtyGrams: 250, daysLeft: 1),
    PantryItem(name: 'Banana', qtyGrams: 600, daysLeft: 10),
  ];

  final Map<String, int> riskScores = {};
  double? temperature;
  int? humidity;
  bool isLoading = false;
  String? errorMessage;

  Future<void> assessItems() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final Map<String, int> results = {};

      for (final item in items) {
        final assessment = await RiskAssessmentService.assessPantryItem(
          item: item,
          latitude: 18.5204,
          longitude: 73.8567,
        );

        results[item.name] = assessment.riskScore;

        temperature = assessment.weather.temperature;
        humidity = assessment.weather.humidity;
      }

      setState(() {
        riskScores
          ..clear()
          ..addAll(results);
        isLoading = false;
      });
    } catch (error) {
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    assessItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Food Risk Assessment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pune Weather',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: isLoading && temperature == null
                  ? const CircularProgressIndicator()
                  : errorMessage != null
                  ? Text(errorMessage!)
                  : Text(
                      temperature == null
                          ? 'Weather not loaded'
                          : 'Temperature: ${temperature!.toStringAsFixed(1)} °C\n'
                                'Humidity: $humidity%',
                    ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Inventory Risk Scores',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          ...items.map((item) {
            final score = riskScores[item.name];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${item.qtyGrams.toStringAsFixed(0)} g • '
                      '${item.daysLeft} days left',
                    ),
                    const SizedBox(height: 10),
                    if (score != null)
                      RiskIndicator(score: score)
                    else
                      const Text('Calculating risk...'),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: isLoading ? null : assessItems,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Assessment'),
          ),
        ],
      ),
    );
  }
}
