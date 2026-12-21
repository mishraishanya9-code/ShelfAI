import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _CategoryStat {
  final String category;
  final int savedCount;
  final int wastedCount;

  const _CategoryStat({
    required this.category,
    required this.savedCount,
    required this.wastedCount,
  });

  double get saveRate {
    final total = savedCount + wastedCount;
    if (total == 0) return 100.0;
    return (savedCount / total) * 100.0;
  }

  _CategoryStat copyWith({int? savedCount, int? wastedCount}) {
    return _CategoryStat(
      category: category,
      savedCount: savedCount ?? this.savedCount,
      wastedCount: wastedCount ?? this.wastedCount,
    );
  }
}

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final TextEditingController _ingredientController = TextEditingController();
  final TextEditingController _riskController = TextEditingController();

  final Map<String, int> _riskScores = {
    'spinach': 90,
    'tomato': 80,
    'milk': 60,
    'banana': 50,
  };

  List<_CategoryStat> _categories = [];

  @override
  void initState() {
    super.initState();
    _initCategories();
  }

  void _initCategories() {
    _categories = const [
      _CategoryStat(category: 'Vegetables', savedCount: 14, wastedCount: 2),
      _CategoryStat(category: 'Dairy', savedCount: 8, wastedCount: 2),
      _CategoryStat(category: 'Fruits', savedCount: 10, wastedCount: 3),
      _CategoryStat(category: 'Grains & Staples', savedCount: 12, wastedCount: 0),
    ];
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    _riskController.dispose();
    super.dispose();
  }

  void _addOrUpdateRisk() {
    final name = _ingredientController.text.trim().toLowerCase();
    final score = int.tryParse(_riskController.text.trim());

    if (name.isEmpty || score == null || score < 0 || score > 100) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: const Text('Enter an ingredient name and a risk score (0–100).'),
        ),
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _riskScores[name] = score;
      _ingredientController.clear();
      _riskController.clear();
    });
  }

  void _resetData() {
    HapticFeedback.mediumImpact();
    setState(() {
      _riskScores
        ..clear()
        ..addAll({
          'spinach': 90,
          'tomato': 80,
          'milk': 60,
          'banana': 50,
        });
      _initCategories();
    });
  }

  MaterialColor _riskColor(int score) {
    if (score >= 70) return Colors.red;
    if (score >= 40) return Colors.orange;
    return Colors.green;
  }

  String _riskLabel(int score) {
    if (score >= 70) return 'Urgent';
    if (score >= 40) return 'Watch';
    return 'Safe';
  }

  Color _barColor(double rate) {
    if (rate >= 80) return Colors.green.shade600;
    if (rate >= 60) return Colors.amber.shade700;
    return Colors.redAccent.shade200;
  }

  String _rankLabel(double saveRate) {
    if (saveRate >= 85) return 'Eco Champion';
    if (saveRate >= 70) return 'Zero-Waste Hero';
    if (saveRate >= 50) return 'Smart Saver';
    return 'Kitchen Rookie';
  }

  @override
  Widget build(BuildContext context) {
    final totalSaved =
        _categories.fold<int>(0, (sum, item) => sum + item.savedCount);
    final totalWasted =
        _categories.fold<int>(0, (sum, item) => sum + item.wastedCount);
    final totalItems = totalSaved + totalWasted;
    final saveRate = totalItems == 0 ? 0.0 : (totalSaved / totalItems) * 100.0;
    final estimatedSavings = totalSaved * 45.0;
    final highRiskCount =
        _riskScores.values.where((score) => score >= 70).length;
    final co2SavedKg = totalSaved * 2.5;
    final mealsRescued = (totalSaved / 3).floor();
    final rank = _rankLabel(saveRate);

    final sortedRisk = _riskScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topRiskText = sortedRisk.isNotEmpty
        ? '${sortedRisk.first.key} (${sortedRisk.first.value}%)'
        : 'none tracked';

    final insights = <String>[
      'Top spoilage watch right now: $topRiskText.',
      'You have rescued $totalSaved food items this month (~$mealsRescued meals).',
      if (highRiskCount > 0)
        '$highRiskCount ingredient(s) are at 70%+ risk—check the Recipes tab to use them first.'
      else
        'All tracked ingredients are currently low-to-moderate risk.',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7F5),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analytics',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21),
            ),
            Text(
              'ShelfLife AI • Waste & Savings',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reset demo values',
            onPressed: _resetData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F766E),
                  Color(0xFF2B9348),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Impact Summary',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.amberAccent,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            rank,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '~${co2SavedKg.toStringAsFixed(1)} kg CO2 prevented • ~$mealsRescued meals rescued',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ingredient Risk Tracker',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Tap × to remove',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _ingredientController,
                          onSubmitted: (_) => _addOrUpdateRisk(),
                          decoration: InputDecoration(
                            labelText: 'Ingredient (e.g. potato)',
                            filled: true,
                            fillColor: const Color(0xFFF8FAF9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _riskController,
                          keyboardType: TextInputType.number,
                          onSubmitted: (_) => _addOrUpdateRisk(),
                          decoration: InputDecoration(
                            labelText: 'Risk (0–100)',
                            filled: true,
                            fillColor: const Color(0xFFF8FAF9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _addOrUpdateRisk,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add / Update Risk Score'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _riskScores.entries.map((entry) {
                      final color = _riskColor(entry.value);
                      return Chip(
                        backgroundColor: color.withValues(alpha: 0.1),
                        side: BorderSide(color: color.withValues(alpha: 0.35)),
                        label: Text(
                          '${entry.key} • ${entry.value}% (${_riskLabel(entry.value)})',
                          style: TextStyle(
                            color: color.shade800,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        onDeleted: () {
                          HapticFeedback.selectionClick();
                          setState(() => _riskScores.remove(entry.key));
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  title: 'Items Saved',
                  value: '$totalSaved',
                  icon: Icons.eco_rounded,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'Est. Savings',
                  value: '₹${estimatedSavings.toStringAsFixed(0)}',
                  icon: Icons.currency_rupee_rounded,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  title: 'Save Rate',
                  value: '${saveRate.toStringAsFixed(0)}%',
                  icon: Icons.trending_up_rounded,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'High Risk (70%+)',
                  value: '$highRiskCount',
                  icon: Icons.warning_amber_rounded,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Category Performance',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap - or + to adjust saved counts',
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          ...List.generate(_categories.length, (index) {
            final cat = _categories[index];
            final color = _barColor(cat.saveRate);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.category,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            '${cat.saveRate.toStringAsFixed(0)}% saved',
                            style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${cat.savedCount} saved • ${cat.wastedCount} wasted',
                            style: const TextStyle(fontSize: 12),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: cat.savedCount > 0
                                ? () {
                                    HapticFeedback.lightImpact();
                                    setState(() {
                                      _categories[index] = cat.copyWith(
                                        savedCount: cat.savedCount - 1,
                                      );
                                    });
                                  }
                                : null,
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                _categories[index] = cat.copyWith(
                                  savedCount: cat.savedCount + 1,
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
                    value: (cat.saveRate / 100.0).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
          const Text(
            'Smart Insights',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...insights.map(
            (tip) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Colors.amber,
                    size: 20,
                  ),
                ),
                title: Text(
                  tip,
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
        ],
      ),
    );
  }
}