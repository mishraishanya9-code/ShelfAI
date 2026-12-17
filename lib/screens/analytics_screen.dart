import 'package:flutter/material.dart';
import '../models/waste_analytics.dart';
import '../services/analytics_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();
  final TextEditingController _ingredientController = TextEditingController();
  final TextEditingController _riskController = TextEditingController();

  final Map<String, int> _currentRiskScores = {
    'tomato': 80,
    'spinach': 90,
    'banana': 50,
    'milk': 60,
  };

  late List<CategoryWasteStat> _categories;

  @override
  void initState() {
    super.initState();
    _categories = [
      CategoryWasteStat(category: 'Vegetables', savedCount: 14, wastedCount: 2),
      CategoryWasteStat(category: 'Dairy', savedCount: 8, wastedCount: 2),
      CategoryWasteStat(category: 'Fruits', savedCount: 10, wastedCount: 3),
      CategoryWasteStat(category: 'Grains & Staples', savedCount: 12, wastedCount: 0),
    ];
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    _riskController.dispose();
    super.dispose();
  }

  void _addOrUpdateRiskScore() {
    final name = _ingredientController.text.trim().toLowerCase();
    final score = int.tryParse(_riskController.text.trim());

    if (name.isEmpty || score == null || score < 0 || score > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an ingredient name and a risk score from 0 to 100.'),
        ),
      );
      return;
    }

    setState(() {
      _currentRiskScores[name] = score;
      _ingredientController.clear();
      _riskController.clear();
    });
  }

  WasteAnalyticsSummary _buildCustomSummary() {
    final expiringSoonCount =
        _currentRiskScores.values.where((score) => score >= 70).length;

    final totalSaved =
        _categories.fold<int>(0, (sum, item) => sum + item.savedCount);
    final totalWasted =
        _categories.fold<int>(0, (sum, item) => sum + item.wastedCount);
    final totalItems = totalSaved + totalWasted;

    final reductionPct =
        totalItems == 0 ? 0.0 : (totalSaved / totalItems) * 100;

    final highestRiskEntries = _currentRiskScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topRiskLabel = highestRiskEntries.isNotEmpty
        ? '${highestRiskEntries.first.key} (${highestRiskEntries.first.value}%)'
        : 'none';

    return WasteAnalyticsSummary(
      itemsSavedThisMonth: totalSaved,
      itemsExpiringSoon: expiringSoonCount,
      estimatedMoneySaved: totalSaved * 45.0,
      wasteReductionPercentage: reductionPct,
      categoryBreakdown: _categories,
      insights: [
        'Highest tracked risk item right now: $topRiskLabel.',
        'Using the Reverse Meal Planner saved $totalSaved items from expiring this month.',
        if (expiringSoonCount > 0)
          '$expiringSoonCount ingredient(s) currently have a risk score of 70% or higher.'
        else
          'No critical high-risk items right now—inventory is well balanced.',
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _buildCustomSummary();
    final baseSummary = _analyticsService.getMonthlySummary(
      riskScores: _currentRiskScores,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Waste & Savings Analytics'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Insert Custom Ingredient Risk',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _ingredientController,
                          decoration: const InputDecoration(
                            labelText: 'Ingredient (e.g. potato)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _riskController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Risk (0-100)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _addOrUpdateRiskScore,
                      icon: const Icon(Icons.add),
                      label: const Text('Update Risk Score'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _currentRiskScores.entries
                        .map(
                          (entry) => Chip(
                            label: Text('${entry.key}: ${entry.value}%'),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: 'Items Saved',
                  value: '${summary.itemsSavedThisMonth}',
                  icon: Icons.eco,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: 'Est. Savings',
                  value: '₹${summary.estimatedMoneySaved.toStringAsFixed(0)}',
                  icon: Icons.currency_rupee,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: 'Save Rate',
                  value: '${summary.wasteReductionPercentage.toStringAsFixed(0)}%',
                  icon: Icons.trending_up,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: 'High Risk Now',
                  value: '${summary.itemsExpiringSoon}',
                  icon: Icons.warning_amber_rounded,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Category Performance (Tap + to log saved item)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...List.generate(_categories.length, (index) {
            final cat = _categories[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          cat.category,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            Text(
                              '${cat.savedCount} saved • ${cat.wastedCount} wasted',
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Increment saved count',
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () {
                                setState(() {
                                  _categories[index] = CategoryWasteStat(
                                    category: cat.category,
                                    savedCount: cat.savedCount + 1,
                                    wastedCount: cat.wastedCount,
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: cat.saveRate / 100,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          const Text(
            'Smart Insights',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...summary.insights.map(
            (tip) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.lightbulb_outline, color: Colors.amber),
                title: Text(tip),
              ),
            ),
          ),
          if (baseSummary.itemsSavedThisMonth != summary.itemsSavedThisMonth)
            Text(
              'Baseline service reference: ${baseSummary.itemsSavedThisMonth} items',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}