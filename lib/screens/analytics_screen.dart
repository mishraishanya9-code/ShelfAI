import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _ReportScope { daily, weekly, monthly }

class _MoneyEntry {
  final String id;
  final String label;
  final String category;
  final double amount;
  final bool isVerified;
  final String source;
  final String updatedAt;

  const _MoneyEntry({
    required this.id,
    required this.label,
    required this.category,
    required this.amount,
    required this.isVerified,
    required this.source,
    required this.updatedAt,
  });

  _MoneyEntry copyWith({
    String? label,
    String? category,
    double? amount,
    bool? isVerified,
    String? source,
    String? updatedAt,
  }) {
    return _MoneyEntry(
      id: id,
      label: label ?? this.label,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      isVerified: isVerified ?? this.isVerified,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'category': category,
        'amount': amount,
        'isVerified': isVerified,
        'source': source,
        'updatedAt': updatedAt,
      };

  factory _MoneyEntry.fromJson(Map<String, dynamic> json) => _MoneyEntry(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? 'Entry',
        category: json['category'] as String? ?? 'Vegetables',
        amount: (json['amount'] as num?)?.toDouble() ?? 45.0,
        isVerified: json['isVerified'] as bool? ?? (json['isActual'] as bool? ?? false),
        source: json['source'] as String? ?? 'Manual',
        updatedAt: json['updatedAt'] as String? ?? '2026-12-26T00:00:00.000',
      );
}

class _WeekBucket {
  final String label;
  final String dateRange;
  final List<String> saved;
  final List<String> lost;
  final List<_MoneyEntry> moneySaved;
  final List<_MoneyEntry> moneyLost;

  const _WeekBucket({
    required this.label,
    required this.dateRange,
    required this.saved,
    required this.lost,
    this.moneySaved = const [],
    this.moneyLost = const [],
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'dateRange': dateRange,
        'saved': saved,
        'lost': lost,
        'moneySaved': moneySaved.map((e) => e.toJson()).toList(),
        'moneyLost': moneyLost.map((e) => e.toJson()).toList(),
      };

  factory _WeekBucket.fromJson(Map<String, dynamic> json) => _WeekBucket(
        label: json['label'] as String? ?? 'W1',
        dateRange: json['dateRange'] as String? ?? '',
        saved: List<String>.from(json['saved'] as List? ?? const []),
        lost: List<String>.from(json['lost'] as List? ?? const []),
        moneySaved: (json['moneySaved'] as List? ?? const [])
            .map((e) => _MoneyEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        moneyLost: (json['moneyLost'] as List? ?? const [])
            .map((e) => _MoneyEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class _MonthPeriod {
  final int year;
  final int month;
  final List<_WeekBucket> weeks;

  const _MonthPeriod({
    required this.year,
    required this.month,
    required this.weeks,
  });

  String get shortTitle {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${names[month - 1]} $year';
  }

  Map<String, dynamic> toJson() => {
        'year': year,
        'month': month,
        'weeks': weeks.map((w) => w.toJson()).toList(),
      };

  factory _MonthPeriod.fromJson(Map<String, dynamic> json) => _MonthPeriod(
        year: json['year'] as int? ?? 2026,
        month: json['month'] as int? ?? 12,
        weeks: (json['weeks'] as List? ?? const [])
            .map((w) => _WeekBucket.fromJson(Map<String, dynamic>.from(w as Map)))
            .toList(),
      );
}

class _SpoilageItemDetail {
  final String name;
  final int riskScore;
  final String category;
  final String storage;
  final String shelfLifeLeft;
  final String reason;
  final String bestAction;

  const _SpoilageItemDetail({
    required this.name,
    required this.riskScore,
    required this.category,
    required this.storage,
    required this.shelfLifeLeft,
    required this.reason,
    required this.bestAction,
  });

  _SpoilageItemDetail copyWith({int? riskScore}) {
    return _SpoilageItemDetail(
      name: name,
      riskScore: riskScore ?? this.riskScore,
      category: category,
      storage: storage,
      shelfLifeLeft: shelfLifeLeft,
      reason: reason,
      bestAction: bestAction,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'riskScore': riskScore,
        'category': category,
        'storage': storage,
        'shelfLifeLeft': shelfLifeLeft,
        'reason': reason,
        'bestAction': bestAction,
      };

  factory _SpoilageItemDetail.fromJson(Map<String, dynamic> json) =>
      _SpoilageItemDetail(
        name: json['name'] as String? ?? 'Item',
        riskScore: json['riskScore'] as int? ?? 50,
        category: json['category'] as String? ?? 'Tracked Pantry',
        storage: json['storage'] as String? ?? 'Check fridge / pantry',
        shelfLifeLeft: json['shelfLifeLeft'] as String? ?? '2–3 days',
        reason: json['reason'] as String? ?? 'Logged in risk tracker.',
        bestAction: json['bestAction'] as String? ?? 'Use in next meal.',
      );
}

class _CategoryConfig {
  final String category;
  final List<String> hints;

  const _CategoryConfig({
    required this.category,
    required this.hints,
  });
}

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> with SingleTickerProviderStateMixin {
  static const int _schemaVersion = 6;
  static const String _monthsPrefsKey = 'shelflife_analytics_months_v6';
  static const String _riskPrefsKey = 'shelflife_analytics_risk_v6';

  final TextEditingController _ingredientController = TextEditingController();
  final TextEditingController _riskController = TextEditingController();
  late final AnimationController _mascotController;

  static const List<_CategoryConfig> _categoryConfigs = [
    _CategoryConfig(category: 'Vegetables', hints: ['Palak', 'Tomatoes', 'Carrots', 'Bhindi', 'Methi']),
    _CategoryConfig(category: 'Dairy', hints: ['Toned Milk', 'Curd', 'Paneer', 'Desi Ghee']),
    _CategoryConfig(category: 'Fruits', hints: ['Bananas', 'Apples', 'Oranges', 'Papaya']),
    _CategoryConfig(category: 'Grains & Staples', hints: ['Basmati Rice', 'Wheat Atta', 'Rolled Oats', 'Toor Dal']),
  ];

  final Map<String, _SpoilageItemDetail> _riskItems = {};
  List<_MonthPeriod> _months = [];
  int _monthIndex = 2;
  int _weekIndex = 3;
  bool _showWholeMonth = false;
  int _celebrationNonce = 0;

  @override
  void initState() {
    super.initState();
    _mascotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _initDefaultData();
    _loadPersistedData();
  }

  void _triggerMascotCheer() {
    setState(() => _celebrationNonce += 1);
    _mascotController
      ..stop()
      ..duration = const Duration(milliseconds: 520)
      ..forward(from: 0).then((_) {
        if (!mounted) return;
        _mascotController
          ..duration = const Duration(milliseconds: 2200)
          ..repeat(reverse: true);
      });
  }

  void _initDefaultData() {
    _riskItems
      ..clear()
      ..addAll({
        'palak': const _SpoilageItemDetail(
          name: 'Palak (Spinach)',
          riskScore: 90,
          category: 'Vegetables',
          storage: 'Crisper drawer (unwashed)',
          shelfLifeLeft: '< 24 hours',
          reason: 'High leaf moisture accelerates wilting and yellowing.',
          bestAction: 'Make palak paneer, dal palak, or freeze blanched cubes.',
        ),
        'tomato': const _SpoilageItemDetail(
          name: 'Tomato',
          riskScore: 80,
          category: 'Vegetables',
          storage: 'Countertop / fridge edge',
          shelfLifeLeft: '1–2 days',
          reason: 'Softening skins invite mold once fully ripe.',
          bestAction: 'Simmer into a tadka base, rasam, or chutney.',
        ),
        'milk': const _SpoilageItemDetail(
          name: 'Toned Milk',
          riskScore: 60,
          category: 'Dairy',
          storage: 'Refrigerator shelf',
          shelfLifeLeft: '2–3 days',
          reason: 'Door openings warm the carton over time.',
          bestAction: 'Boil thoroughly or set into curd / paneer.',
        ),
        'banana': const _SpoilageItemDetail(
          name: 'Banana',
          riskScore: 50,
          category: 'Fruits',
          storage: 'Kitchen counter',
          shelfLifeLeft: '3–4 days',
          reason: 'Ripening gas speeds up browning nearby.',
          bestAction: 'Add to oats/smoothies or peel and freeze.',
        ),
      });

    _months = [
      const _MonthPeriod(
        year: 2026,
        month: 10,
        weeks: [
          _WeekBucket(label: 'W1', dateRange: 'Oct 1–7', saved: ['Vegetables: Basmati Rice', 'Dairy: Toned Milk'], lost: ['Vegetables: Lettuce']),
          _WeekBucket(label: 'W2', dateRange: 'Oct 8–14', saved: ['Vegetables: Palak', 'Fruits: Apples'], lost: ['Dairy: Fresh Cream']),
          _WeekBucket(label: 'W3', dateRange: 'Oct 15–21', saved: ['Grains & Staples: Wheat Atta', 'Dairy: Curd'], lost: ['Fruits: Strawberries']),
          _WeekBucket(label: 'W4', dateRange: 'Oct 22–31', saved: ['Vegetables: Carrots', 'Fruits: Bananas'], lost: ['Grains & Staples: Leftover Poha']),
        ],
      ),
      const _MonthPeriod(
        year: 2026,
        month: 11,
        weeks: [
          _WeekBucket(label: 'W1', dateRange: 'Nov 1–7', saved: ['Vegetables: Palak', 'Dairy: Paneer'], lost: ['Vegetables: Coriander']),
          _WeekBucket(label: 'W2', dateRange: 'Nov 8–14', saved: ['Vegetables: Tomatoes', 'Grains & Staples: Toor Dal'], lost: ['Dairy: Cheese Slice']),
          _WeekBucket(label: 'W3', dateRange: 'Nov 15–21', saved: ['Vegetables: Bhindi', 'Fruits: Oranges'], lost: ['Fruits: Grapes']),
          _WeekBucket(label: 'W4', dateRange: 'Nov 22–30', saved: ['Dairy: Desi Ghee', 'Fruits: Papaya'], lost: ['Vegetables: Radish']),
        ],
      ),
      const _MonthPeriod(
        year: 2026,
        month: 12,
        weeks: [
          _WeekBucket(label: 'W1', dateRange: 'Dec 1–7', saved: ['Vegetables: Palak', 'Grains & Staples: Basmati Rice'], lost: ['Vegetables: Lettuce']),
          _WeekBucket(label: 'W2', dateRange: 'Dec 8–14', saved: ['Vegetables: Bhindi', 'Dairy: Curd'], lost: ['Dairy: Fresh Cream', 'Fruits: Grapes']),
          _WeekBucket(label: 'W3', dateRange: 'Dec 15–21', saved: ['Vegetables: Tomatoes', 'Dairy: Paneer'], lost: ['Vegetables: Coriander']),
          _WeekBucket(label: 'W4', dateRange: 'Dec 22–28', saved: ['Grains & Staples: Rolled Oats', 'Fruits: Apples'], lost: ['Fruits: Avocado']),
          _WeekBucket(label: 'Upcoming', dateRange: 'Dec 29–31', saved: [], lost: []),
        ],
      ),
    ];
    _monthIndex = _months.length - 1;
    _weekIndex = 3;
    _showWholeMonth = false;
  }

  Future<void> _loadPersistedData() async {
    final prefs = await SharedPreferences.getInstance();
    final monthsRaw = prefs.getString(_monthsPrefsKey);
    final riskRaw = prefs.getString(_riskPrefsKey);
    if (!mounted) return;

    List<_MonthPeriod>? loadedMonths;
    Map<String, _SpoilageItemDetail>? loadedRisk;

    if (monthsRaw != null && monthsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(monthsRaw);
        final list = decoded is Map ? (decoded['months'] as List? ?? const []) : (decoded as List);
        final parsed = list.map((e) => _MonthPeriod.fromJson(Map<String, dynamic>.from(e as Map))).toList();
        if (parsed.isNotEmpty) loadedMonths = parsed;
      } catch (_) {}
    }

    if (riskRaw != null && riskRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(riskRaw) as Map;
        loadedRisk = {
          for (final entry in decoded.entries)
            entry.key.toString(): _SpoilageItemDetail.fromJson(Map<String, dynamic>.from(entry.value as Map)),
        };
      } catch (_) {}
    }

    if (loadedMonths == null && loadedRisk == null) return;

    setState(() {
      if (loadedMonths != null) {
        _months = loadedMonths;
        _monthIndex = _monthIndex.clamp(0, _months.length - 1);
        _weekIndex = _weekIndex.clamp(0, _months[_monthIndex].weeks.length - 1);
      }
      if (loadedRisk != null) {
        _riskItems
          ..clear()
          ..addAll(loadedRisk);
      }
    });
  }

  Future<void> _persistMonths() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _monthsPrefsKey,
      jsonEncode({
        'schemaVersion': _schemaVersion,
        'months': _months.map((m) => m.toJson()).toList(),
      }),
    );
  }

  Future<void> _persistRiskItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_riskPrefsKey, jsonEncode({for (final e in _riskItems.entries) e.key: e.value.toJson()}));
  }

  @override
  void dispose() {
    _mascotController.dispose();
    _ingredientController.dispose();
    _riskController.dispose();
    super.dispose();
  }

  _MonthPeriod get _currentMonth => _months[_monthIndex];
  _WeekBucket get _currentWeek => _currentMonth.weeks[_weekIndex];

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(message),
        ),
      );
  }

  String _formatEntry(String category, String name) => '$category: $name';
  String _categoryOf(String entry) => entry.contains(':') ? entry.substring(0, entry.indexOf(':')).trim() : 'General';

  ({double verified, double estimated, double total}) _ledgerBreakdown({
    required List<String> items,
    required List<_MoneyEntry> moneyEntries,
  }) {
    final verified = moneyEntries.where((e) => e.isVerified).fold<double>(0, (s, e) => s + e.amount);
    final explicitUnverified = moneyEntries.where((e) => !e.isVerified).fold<double>(0, (s, e) => s + e.amount);
    final linkedCount = moneyEntries.length.clamp(0, items.length);
    final fallbackCount = (items.length - linkedCount).clamp(0, items.length);
    final estimated = explicitUnverified + (fallbackCount * 45.0);
    return (verified: verified, estimated: estimated, total: verified + estimated);
  }

  Future<void> _openAddEntryDialog({required bool isLost, String? initialCategory}) async {
    final nameController = TextEditingController();
    final amountController = TextEditingController(text: '45');
    var selectedCategory = initialCategory ?? _categoryConfigs.first.category;
    var source = 'Manual';
    var markVerified = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final activeCfg = _categoryConfigs.firstWhere(
            (c) => c.category == selectedCategory,
            orElse: () => _categoryConfigs.first,
          );
          return AlertDialog(
            title: Text(isLost ? 'Log Lost Item & Money' : 'Log Saved Item & Money'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categoryConfigs.map((c) => DropdownMenuItem(value: c.category, child: Text(c.category))).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedCategory = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: isLost ? 'Which item was lost?' : 'Which item was saved?',
                      hintText: 'e.g. ${activeCfg.hints.first}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: isLost ? 'Money Lost (₹)' : 'Money Saved (₹)',
                      prefixText: '₹ ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: source,
                    decoration: const InputDecoration(labelText: 'Verification Source'),
                    items: const [
                      DropdownMenuItem(value: 'Manual', child: Text('Manual entry')),
                      DropdownMenuItem(value: 'Bill/Receipt', child: Text('Bill / receipt check')),
                      DropdownMenuItem(value: 'Pantry Sync', child: Text('Pantry cross-check')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => source = val);
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as verified amount', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Off = counts as estimate', style: TextStyle(fontSize: 11.5)),
                    value: markVerified,
                    onChanged: (v) => setDialogState(() => markVerified = v),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: activeCfg.hints
                        .map((hint) => ActionChip(label: Text(hint, style: const TextStyle(fontSize: 11.5)), onPressed: () => nameController.text = hint))
                        .toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(isLost ? 'Save Loss' : 'Save Entry')),
            ],
          );
        },
      ),
    );

    final rawName = nameController.text.trim();
    final parsedAmount = double.tryParse(amountController.text.trim());
    nameController.dispose();
    amountController.dispose();

    if (confirmed != true || rawName.isEmpty) return;
    if (parsedAmount == null || parsedAmount < 0) {
      _notify('Enter a valid non-negative ₹ amount.');
      return;
    }

    final formatted = _formatEntry(selectedCategory, rawName);
    final weeks = List<_WeekBucket>.from(_currentMonth.weeks);
    final week = weeks[_weekIndex];
    final saved = List<String>.from(week.saved);
    final lost = List<String>.from(week.lost);
    final moneySaved = List<_MoneyEntry>.from(week.moneySaved);
    final moneyLost = List<_MoneyEntry>.from(week.moneyLost);

    if (parsedAmount > 2000) _notify('High ₹ value logged — double-check receipt.');

    final entry = _MoneyEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      label: rawName,
      category: selectedCategory,
      amount: parsedAmount,
      isVerified: markVerified,
      source: source,
      updatedAt: DateTime.now().toIso8601String(),
    );

    if (isLost) {
      lost.add(formatted);
      moneyLost.add(entry);
    } else {
      saved.add(formatted);
      moneySaved.add(entry);
    }

    weeks[_weekIndex] = _WeekBucket(
      label: week.label,
      dateRange: week.dateRange,
      saved: saved,
      lost: lost,
      moneySaved: moneySaved,
      moneyLost: moneyLost,
    );

    HapticFeedback.lightImpact();
    setState(() => _months[_monthIndex] = _MonthPeriod(year: _currentMonth.year, month: _currentMonth.month, weeks: weeks));
    if (!isLost) _triggerMascotCheer();
    _persistMonths();
    _notify(
      isLost
          ? 'Logged loss "$formatted" (₹${parsedAmount.toStringAsFixed(0)})'
          : 'Saved "$formatted" (₹${parsedAmount.toStringAsFixed(0)})',
    );
  }

  Future<void> _openMoneyPortal({required bool isLost, _MoneyEntry? editing}) async {
    if (_showWholeMonth) {
      _notify('Select a single week chip to add or edit money.');
      return;
    }
    final labelCtrl = TextEditingController(text: editing?.label ?? '');
    final amtCtrl = TextEditingController(text: editing != null ? editing.amount.toStringAsFixed(0) : '');
    var category = editing?.category ?? _categoryConfigs.first.category;
    var source = editing?.source ?? 'Bill/Receipt';
    var isVerified = editing?.isVerified ?? true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            editing == null
                ? (isLost ? 'Add Money Lost' : 'Add Money Saved')
                : (isLost ? 'Edit Lost Entry' : 'Edit Saved Entry'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categoryConfigs.map((c) => DropdownMenuItem(value: c.category, child: Text(c.category))).toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: labelCtrl,
                  decoration: InputDecoration(
                    labelText: isLost ? 'Note (e.g. Spoiled tomatoes)' : 'Note (e.g. Bulk atta discount)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (₹)', prefixText: '₹ '),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: source,
                  decoration: const InputDecoration(labelText: 'Proof / Source'),
                  items: const [
                    DropdownMenuItem(value: 'Bill/Receipt', child: Text('Bill / receipt')),
                    DropdownMenuItem(value: 'Manual', child: Text('Manual adjustment')),
                    DropdownMenuItem(value: 'Pantry Sync', child: Text('Pantry cross-check')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => source = v);
                  },
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Verified amount', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  value: isVerified,
                  onChanged: (v) => setDialogState(() => isVerified = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(editing == null ? 'Add ₹' : 'Update')),
          ],
        ),
      ),
    );

    final amt = double.tryParse(amtCtrl.text.trim());
    final note = labelCtrl.text.trim().isEmpty ? (isLost ? 'Loss entry' : 'Savings entry') : labelCtrl.text.trim();
    labelCtrl.dispose();
    amtCtrl.dispose();

    if (ok != true || amt == null || amt <= 0) {
      if (ok == true) _notify('Enter a valid amount greater than ₹0.');
      return;
    }
    if (amt > 2000) _notify('High ₹ value logged — double-check receipt.');

    final weeks = List<_WeekBucket>.from(_currentMonth.weeks);
    final week = weeks[_weekIndex];
    final targetList = List<_MoneyEntry>.from(isLost ? week.moneyLost : week.moneySaved);

    final entry = _MoneyEntry(
      id: editing?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      label: note,
      category: category,
      amount: amt,
      isVerified: isVerified,
      source: source,
      updatedAt: DateTime.now().toIso8601String(),
    );

    if (editing != null) {
      final idx = targetList.indexWhere((e) => e.id == editing.id);
      if (idx != -1) targetList[idx] = entry;
    } else {
      targetList.add(entry);
    }

    weeks[_weekIndex] = _WeekBucket(
      label: week.label,
      dateRange: week.dateRange,
      saved: week.saved,
      lost: week.lost,
      moneySaved: isLost ? week.moneySaved : targetList,
      moneyLost: isLost ? targetList : week.moneyLost,
    );

    setState(() => _months[_monthIndex] = _MonthPeriod(year: _currentMonth.year, month: _currentMonth.month, weeks: weeks));
    if (!isLost) _triggerMascotCheer();
    _persistMonths();
    _notify(
      editing == null
          ? 'Added ₹${amt.toStringAsFixed(0)} ${isLost ? "loss" : "savings"} to ${week.label}'
          : 'Updated ₹${amt.toStringAsFixed(0)} ${isLost ? "loss" : "savings"} entry',
    );
  }

  void _showMoneyAuditSheet({bool initialLost = false}) {
    if (_showWholeMonth) {
      _notify('Switch to a single week chip to inspect/edit its audit trail.');
      return;
    }
    var showLost = initialLost;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final entries = showLost ? _currentWeek.moneyLost : _currentWeek.moneySaved;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Money Audit • ${_currentWeek.label}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _openMoneyPortal(isLost: showLost);
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: Text(showLost ? 'Add Loss ₹' : 'Add Saved ₹'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Saved ₹')),
                      ButtonSegment(value: true, label: Text('Lost ₹')),
                    ],
                    selected: {showLost},
                    onSelectionChanged: (next) => setSheetState(() => showLost = next.first),
                  ),
                  const SizedBox(height: 10),
                  if (entries.isEmpty)
                    Text(
                      'No explicit ₹ ${showLost ? "loss" : "savings"} entries in ${_currentWeek.label} yet.',
                      style: TextStyle(color: Colors.grey.shade600),
                    )
                  else
                    ...entries.map(
                      (e) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${e.label} • ₹${e.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${e.category} • ${e.source} • ${e.isVerified ? "Verified" : "Estimate"}\nUpdated: ${e.updatedAt.substring(0, 16).replaceFirst("T", " ")}'),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            Navigator.pop(context);
                            await _openMoneyPortal(isLost: showLost, editing: e);
                            setSheetState(() {});
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _removeEntry({required bool isLost, required String entry}) {
    if (_showWholeMonth) {
      _notify('Switch to a single week chip to remove items.');
      return;
    }
    final weeks = List<_WeekBucket>.from(_currentMonth.weeks);
    final week = weeks[_weekIndex];
    final saved = List<String>.from(week.saved);
    final lost = List<String>.from(week.lost);
    final moneySaved = List<_MoneyEntry>.from(week.moneySaved);
    final moneyLost = List<_MoneyEntry>.from(week.moneyLost);

    final removed = isLost ? lost.remove(entry) : saved.remove(entry);
    if (!removed) return;

    final label = entry.contains(':') ? entry.substring(entry.indexOf(':') + 1).trim() : entry;
    final targetMoney = isLost ? moneyLost : moneySaved;
    final idx = targetMoney.indexWhere((m) => m.label.toLowerCase() == label.toLowerCase());
    if (idx != -1) targetMoney.removeAt(idx);

    weeks[_weekIndex] = _WeekBucket(
      label: week.label,
      dateRange: week.dateRange,
      saved: saved,
      lost: lost,
      moneySaved: moneySaved,
      moneyLost: moneyLost,
    );
    HapticFeedback.selectionClick();
    setState(() => _months[_monthIndex] = _MonthPeriod(year: _currentMonth.year, month: _currentMonth.month, weeks: weeks));
    _persistMonths();
    _notify('Removed "$entry"');
  }

  void _stepWeek(int delta) {
    final nextWeek = _weekIndex + delta;
    if (nextWeek >= 0 && nextWeek < _currentMonth.weeks.length) {
      setState(() {
        _weekIndex = nextWeek;
        _showWholeMonth = false;
      });
      return;
    }
    if (delta < 0 && _monthIndex > 0) {
      final prevMonth = _months[_monthIndex - 1];
      setState(() {
        _monthIndex -= 1;
        _weekIndex = prevMonth.weeks.length - 1;
        _showWholeMonth = false;
      });
      return;
    }
    if (delta > 0 && _monthIndex < _months.length - 1) {
      setState(() {
        _monthIndex += 1;
        _weekIndex = 0;
        _showWholeMonth = false;
      });
    }
  }

  Future<void> _pickMonthFromCalendar() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_currentMonth.year, _currentMonth.month, 15),
      firstDate: DateTime(2026, 10, 1),
      lastDate: DateTime(2026, 12, 31),
      helpText: 'Jump to a week in your ledger',
    );
    if (picked == null) return;
    final matchedMonth = _months.indexWhere((m) => m.year == picked.year && m.month == picked.month);
    if (matchedMonth == -1) return;
    final matchedWeek = ((picked.day - 1) ~/ 7).clamp(0, _months[matchedMonth].weeks.length - 1);
    setState(() {
      _monthIndex = matchedMonth;
      _weekIndex = matchedWeek;
      _showWholeMonth = false;
    });
  }

  void _addOrUpdateRisk() {
    final key = _ingredientController.text.trim().toLowerCase();
    final score = int.tryParse(_riskController.text.trim());
    if (key.isEmpty || score == null || score < 0 || score > 100) {
      HapticFeedback.vibrate();
      _notify('Enter an ingredient name and risk score (0–100).');
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      final existing = _riskItems[key];
      _riskItems[key] = existing != null
          ? existing.copyWith(riskScore: score)
          : _SpoilageItemDetail(
              name: '${key[0].toUpperCase()}${key.substring(1)}',
              riskScore: score,
              category: 'Tracked Pantry',
              storage: 'Check fridge / pantry',
              shelfLifeLeft: score >= 70 ? '< 48 hours' : '3–5 days',
              reason: score >= 70 ? 'High spoilage risk logged manually.' : 'Moderate-to-low risk based on latest check.',
              bestAction: 'Use in your next meal first.',
            );
      _ingredientController.clear();
      _riskController.clear();
    });
    _persistRiskItems();
  }

  Future<void> _resetData() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_monthsPrefsKey);
    await prefs.remove(_riskPrefsKey);
    if (!mounted) return;
    setState(_initDefaultData);
    _notify('Reset to baseline weeks & cleared saved edits');
  }

  ({
    String label,
    List<String> saved,
    List<String> lost,
    List<_MoneyEntry> moneySaved,
    List<_MoneyEntry> moneyLost,
  }) _reportSlice(_ReportScope scope) {
    switch (scope) {
      case _ReportScope.daily:
        return (
          label: 'Dec 26, 2026 (Today • ${_currentWeek.label})',
          saved: _currentWeek.saved.take(1).toList(),
          lost: _currentWeek.lost.take(1).toList(),
          moneySaved: _currentWeek.moneySaved.take(1).toList(),
          moneyLost: _currentWeek.moneyLost.take(1).toList(),
        );
      case _ReportScope.weekly:
        return (
          label: '${_currentMonth.shortTitle} • ${_currentWeek.label} (${_currentWeek.dateRange})',
          saved: _currentWeek.saved,
          lost: _currentWeek.lost,
          moneySaved: _currentWeek.moneySaved,
          moneyLost: _currentWeek.moneyLost,
        );
      case _ReportScope.monthly:
        return (
          label: _currentMonth.shortTitle,
          saved: [for (final w in _currentMonth.weeks) ...w.saved],
          lost: [for (final w in _currentMonth.weeks) ...w.lost],
          moneySaved: [for (final w in _currentMonth.weeks) ...w.moneySaved],
          moneyLost: [for (final w in _currentMonth.weeks) ...w.moneyLost],
        );
    }
  }

  void _showReportTabsSheet() {
    var scope = _showWholeMonth ? _ReportScope.monthly : _ReportScope.weekly;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final slice = _reportSlice(scope);
          final savedCount = slice.saved.length;
          final lostCount = slice.lost.length;
          final total = savedCount + lostCount;
          final saveRate = total == 0 ? 100.0 : (savedCount / total) * 100.0;
          final savedSplit = _ledgerBreakdown(items: slice.saved, moneyEntries: slice.moneySaved);
          final lostSplit = _ledgerBreakdown(items: slice.lost, moneyEntries: slice.moneyLost);
          final netImpact = savedSplit.total - lostSplit.total;

          final reportText = StringBuffer()
            ..writeln('ShelfLife AI ${scope.name.toUpperCase()} Report (schema v$_schemaVersion) — ${slice.label}')
            ..writeln('Saved: $savedCount | Lost: $lostCount | Save Rate: ${saveRate.toStringAsFixed(1)}%')
            ..writeln('Saved ₹: ₹${savedSplit.total.toStringAsFixed(0)} (Ver: ₹${savedSplit.verified.toStringAsFixed(0)}, Est.: ₹${savedSplit.estimated.toStringAsFixed(0)})')
            ..writeln('Lost ₹: ₹${lostSplit.total.toStringAsFixed(0)} (Ver: ₹${lostSplit.verified.toStringAsFixed(0)}, Est.: ₹${lostSplit.estimated.toStringAsFixed(0)})')
            ..writeln('Net Impact: ${netImpact >= 0 ? "+" : "-"}₹${netImpact.abs().toStringAsFixed(0)}')
            ..writeln('Saved: ${slice.saved.isEmpty ? "None" : slice.saved.join(", ")}')
            ..writeln('Lost: ${slice.lost.isEmpty ? "None" : slice.lost.join(", ")}');

          return DraggableScrollableSheet(
            initialChildSize: 0.82,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (context, scrollController) => ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Reports', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800))),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: reportText.toString()));
                        Navigator.pop(context);
                        _notify('${scope.name} snapshot copied');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedButton<_ReportScope>(
                  segments: const [
                    ButtonSegment(value: _ReportScope.daily, label: Text('Daily')),
                    ButtonSegment(value: _ReportScope.weekly, label: Text('Weekly')),
                    ButtonSegment(value: _ReportScope.monthly, label: Text('Monthly')),
                  ],
                  selected: {scope},
                  onSelectionChanged: (next) => setModalState(() => scope = next.first),
                ),
                const SizedBox(height: 10),
                Text(slice.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.teal.shade700)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Money Saved',
                        value: '₹${savedSplit.total.toStringAsFixed(0)}',
                        subtitle: 'Ver ₹${savedSplit.verified.toStringAsFixed(0)} • Est ₹${savedSplit.estimated.toStringAsFixed(0)}',
                        icon: Icons.eco_rounded,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        title: 'Money Lost',
                        value: '₹${lostSplit.total.toStringAsFixed(0)}',
                        subtitle: 'Ver ₹${lostSplit.verified.toStringAsFixed(0)} • Est ₹${lostSplit.estimated.toStringAsFixed(0)}',
                        icon: Icons.delete_outline_rounded,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _MetricTile(title: 'Save Rate', value: '${saveRate.toStringAsFixed(0)}%', icon: Icons.trending_up_rounded, color: Colors.blue)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        title: 'Net Impact',
                        value: '${netImpact >= 0 ? "+" : "-"}₹${netImpact.abs().toStringAsFixed(0)}',
                        subtitle: '$savedCount saved • $lostCount lost',
                        icon: Icons.account_balance_wallet_outlined,
                        color: netImpact >= 0 ? Colors.teal : Colors.deepOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Saved Money Audit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (slice.moneySaved.isEmpty)
                  Text('No explicit ₹ saved entries yet.', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600))
                else
                  ...slice.moneySaved.map(
                    (m) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m.label} • ${m.category}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${m.source} • ${m.isVerified ? "Verified" : "Estimate"} • ${m.updatedAt.substring(0, 10)}'),
                      trailing: Text('+₹${m.amount.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.green.shade700)),
                    ),
                  ),
                const SizedBox(height: 10),
                const Text('Lost Money Audit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (slice.moneyLost.isEmpty)
                  Text('No explicit ₹ loss entries yet.', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600))
                else
                  ...slice.moneyLost.map(
                    (m) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m.label} • ${m.category}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${m.source} • ${m.isVerified ? "Verified" : "Estimate"} • ${m.updatedAt.substring(0, 10)}'),
                      trailing: Text('-₹${m.amount.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red.shade700)),
                    ),
                  ),
                const SizedBox(height: 12),
                const Text('Saved Items', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                _ChipList(items: slice.saved, color: Colors.green.shade700, emptyText: 'None logged'),
                const SizedBox(height: 12),
                const Text('Lost Items', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                _ChipList(items: slice.lost, color: Colors.red.shade700, emptyText: 'None logged'),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showHighRiskDetails(List<_SpoilageItemDetail> items) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Spoilage Watch (70%+ Risk)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ...items.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.24)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          Text('${item.riskScore}%', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red.shade700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${item.category} • ${item.shelfLifeLeft} • ${item.storage}'),
                      const SizedBox(height: 4),
                      Text('Rescue: ${item.bestAction}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _barColor(double rate) {
    if (rate >= 80) return Colors.green.shade600;
    if (rate >= 60) return Colors.amber.shade700;
    return Colors.redAccent.shade200;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final activeSavedItems = _showWholeMonth ? [for (final w in _currentMonth.weeks) ...w.saved] : _currentWeek.saved;
    final activeLostItems = _showWholeMonth ? [for (final w in _currentMonth.weeks) ...w.lost] : _currentWeek.lost;
    final activeMoneySaved = _showWholeMonth ? [for (final w in _currentMonth.weeks) ...w.moneySaved] : _currentWeek.moneySaved;
    final activeMoneyLost = _showWholeMonth ? [for (final w in _currentMonth.weeks) ...w.moneyLost] : _currentWeek.moneyLost;

    final savedCount = activeSavedItems.length;
    final lostCount = activeLostItems.length;
    final total = savedCount + lostCount;
    final saveRate = total == 0 ? 100.0 : (savedCount / total) * 100.0;
    final savedSplit = _ledgerBreakdown(items: activeSavedItems, moneyEntries: activeMoneySaved);
    final lostSplit = _ledgerBreakdown(items: activeLostItems, moneyEntries: activeMoneyLost);

    final sortedRisk = _riskItems.values.toList()..sort((a, b) => b.riskScore.compareTo(a.riskScore));
    final highRisk = sortedRisk.where((e) => e.riskScore >= 70).toList();

    final periodLabel = _showWholeMonth
        ? _currentMonth.shortTitle
        : '${_currentMonth.shortTitle} • ${_currentWeek.label} (${_currentWeek.dateRange})';

    final mascotMood = total == 0
        ? 'Ready to log'
        : saveRate >= 80
            ? 'Sprout is thriving!'
            : saveRate >= 60
                ? 'Steady pantry'
                : 'Watch spoilage';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6F4),
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        backgroundColor: const Color(0xFFF2F6F4),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Analytics', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
            Text('ShelfLife AI • Verified Ledger', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Money audit & edit', onPressed: () => _showMoneyAuditSheet(), icon: const Icon(Icons.receipt_long_rounded)),
          IconButton(tooltip: 'Add money saved', onPressed: () => _openMoneyPortal(isLost: false), icon: const Icon(Icons.add_card_rounded)),
          IconButton(tooltip: 'Reports', onPressed: _showReportTabsSheet, icon: const Icon(Icons.assessment_outlined)),
          IconButton(tooltip: 'Jump to week', onPressed: _pickMonthFromCalendar, icon: const Icon(Icons.calendar_month_rounded)),
          IconButton(tooltip: 'Reset baseline', onPressed: _resetData, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _SproutMascot(
                      controller: _mascotController,
                      reduceMotion: reduceMotion,
                      saveRate: saveRate,
                      hasEntries: total > 0,
                      cheerKey: _celebrationNonce,
                      onTap: _triggerMascotCheer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(periodLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(
                            '$mascotMood • ${saveRate.toStringAsFixed(0)}% save rate',
                            style: TextStyle(fontSize: 12, color: Colors.teal.shade700, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(onPressed: _monthIndex == 0 && _weekIndex == 0 ? null : () => _stepWeek(-1), icon: const Icon(Icons.chevron_left_rounded)),
                    IconButton(
                      onPressed: _monthIndex == _months.length - 1 && _weekIndex == _currentMonth.weeks.length - 1 ? null : () => _stepWeek(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('All ${_currentMonth.shortTitle}'),
                        selected: _showWholeMonth,
                        onSelected: (_) => setState(() => _showWholeMonth = true),
                      ),
                      const SizedBox(width: 8),
                      ...List.generate(_currentMonth.weeks.length, (i) {
                        final w = _currentMonth.weeks[i];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${w.label} • ${w.dateRange}'),
                            selected: !_showWholeMonth && _weekIndex == i,
                            onSelected: (_) => setState(() {
                              _showWholeMonth = false;
                              _weekIndex = i;
                            }),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  title: 'Money Saved',
                  value: '₹${savedSplit.total.toStringAsFixed(0)}',
                  subtitle: '$savedCount saved • Ver ₹${savedSplit.verified.toStringAsFixed(0)}',
                  icon: Icons.eco_rounded,
                  color: Colors.green,
                  onTap: () => _showMoneyAuditSheet(initialLost: false),
                  animateKey: _celebrationNonce,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'Money Lost',
                  value: '₹${lostSplit.total.toStringAsFixed(0)}',
                  subtitle: '$lostCount lost • Ver ₹${lostSplit.verified.toStringAsFixed(0)}',
                  icon: Icons.delete_outline_rounded,
                  color: Colors.red,
                  onTap: () => _showMoneyAuditSheet(initialLost: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _MetricTile(title: 'Save Rate', value: '${saveRate.toStringAsFixed(0)}%', icon: Icons.trending_up_rounded, color: Colors.blue)),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'High Risk (70%+)',
                  value: '${highRisk.length}',
                  subtitle: highRisk.map((e) => e.name.split(' ').first).join(', '),
                  icon: Icons.warning_amber_rounded,
                  color: Colors.orange,
                  onTap: () => _showHighRiskDetails(highRisk),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PortfolioCard(
                  title: 'Saved',
                  subtitle: '$savedCount items • tap × to remove',
                  color: Colors.green.shade700,
                  items: activeSavedItems,
                  emptyText: _currentWeek.label == 'Upcoming' ? 'Ready for Dec 29–31' : 'No saved items',
                  onRemove: _showWholeMonth ? null : (entry) => _removeEntry(isLost: false, entry: entry),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PortfolioCard(
                  title: 'Lost',
                  subtitle: '$lostCount items • tap × to remove',
                  color: Colors.red.shade700,
                  items: activeLostItems,
                  emptyText: _currentWeek.label == 'Upcoming' ? '0 lost so far' : 'No lost items',
                  onRemove: _showWholeMonth ? null : (entry) => _removeEntry(isLost: true, entry: entry),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Category Performance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ..._categoryConfigs.map((cfg) {
            final catSaved = activeSavedItems.where((e) => _categoryOf(e) == cfg.category).length;
            final catLost = activeLostItems.where((e) => _categoryOf(e) == cfg.category).length;
            final catTotal = catSaved + catLost;
            final rate = catTotal == 0 ? 100.0 : (catSaved / catTotal) * 100.0;
            final color = _barColor(rate);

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
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cfg.category, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            Text('${rate.toStringAsFixed(0)}% • $catSaved saved • $catLost lost', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      if (!_showWholeMonth) ...[
                        _ActionPill(label: '+ Saved', color: Colors.green.shade700, onTap: () => _openAddEntryDialog(isLost: false, initialCategory: cfg.category)),
                        const SizedBox(width: 6),
                        _ActionPill(label: '+ Lost', color: Colors.red.shade700, onTap: () => _openAddEntryDialog(isLost: true, initialCategory: cfg.category)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: (rate / 100.0).clamp(0.0, 1.0)),
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: Colors.grey.shade200)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Ingredient Risk Tracker', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(flex: 2, child: TextField(controller: _ingredientController, decoration: InputDecoration(labelText: 'Ingredient (e.g. potato)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))))),
                      const SizedBox(width: 10),
                      Expanded(child: TextField(controller: _riskController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Risk (0–100)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _addOrUpdateRisk, icon: const Icon(Icons.add_rounded), label: const Text('Add / Update Risk Score'))),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: sortedRisk.map((item) {
                      final isHigh = item.riskScore >= 70;
                      final color = isHigh ? Colors.red : Colors.teal;
                      return Chip(
                        label: Text('${item.name} • ${item.riskScore}%'),
                        backgroundColor: color.withValues(alpha: 0.1),
                        onDeleted: () {
                          setState(() => _riskItems.remove(item.name.split(' ').first.toLowerCase()));
                          _persistRiskItems();
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SproutMascot extends StatelessWidget {
  final AnimationController controller;
  final bool reduceMotion;
  final double saveRate;
  final bool hasEntries;
  final int cheerKey;
  final VoidCallback onTap;

  const _SproutMascot({
    required this.controller,
    required this.reduceMotion,
    required this.saveRate,
    required this.hasEntries,
    required this.cheerKey,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final t = reduceMotion ? 0.5 : controller.value;
          final bob = (t - 0.5) * 6;
          return Transform.translate(
            offset: Offset(0, bob),
            child: child,
          );
        },
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFE7F5EE),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withValues(alpha: 0.25)),
          ),
          child: CustomPaint(
            painter: _SproutPainter(
              saveRate: saveRate,
              hasEntries: hasEntries,
              tilt: reduceMotion ? 0 : math.sin(cheerKey * 1.4) * 0.08,
            ),
          ),
        ),
      ),
    );
  }
}

class _SproutPainter extends CustomPainter {
  final double saveRate;
  final bool hasEntries;
  final double tilt;

  const _SproutPainter({
    required this.saveRate,
    required this.hasEntries,
    required this.tilt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(tilt);

    final stemPaint = Paint()
      ..color = Colors.green.shade700
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 14), const Offset(0, -10), stemPaint);

    final leafPaint = Paint()
      ..color = !hasEntries
          ? Colors.teal.shade400
          : saveRate >= 80
              ? Colors.green.shade500
              : saveRate >= 60
                  ? Colors.amber.shade600
                  : Colors.orange.shade600;

    canvas.drawOval(Rect.fromCenter(center: const Offset(-8, -10), width: 13, height: 8), leafPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(8, -10), width: 13, height: 8), leafPaint);

    final bodyPaint = Paint()..color = const Color(0xFFFDFDFD);
    canvas.drawCircle(const Offset(0, 5), 11, bodyPaint);

    final eyePaint = Paint()..color = Colors.black87;
    canvas.drawCircle(const Offset(-3.8, 3.5), 1.6, eyePaint);
    canvas.drawCircle(const Offset(3.8, 3.5), 1.6, eyePaint);

    final mouthPaint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final smileRect = !hasEntries || saveRate >= 60
        ? Rect.fromCenter(center: const Offset(0, 6.5), width: 7, height: 5)
        : Rect.fromCenter(center: const Offset(0, 9.5), width: 7, height: 5);
    canvas.drawArc(smileRect, !hasEntries || saveRate >= 60 ? 0.15 : math.pi + 0.15, math.pi - 0.3, false, mouthPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SproutPainter oldDelegate) =>
      oldDelegate.saveRate != saveRate ||
      oldDelegate.hasEntries != hasEntries ||
      oldDelegate.tilt != tilt;
}

class _ActionPill extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _ActionPill({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: 0.35))),
        child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
      ),
    );
  }
}

class _PortfolioCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final List<String> items;
  final String emptyText;
  final void Function(String entry)? onRemove;

  const _PortfolioCard({required this.title, required this.subtitle, required this.color, required this.items, required this.emptyText, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.25))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
          Text(subtitle, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(emptyText, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: items.map((entry) {
                final shortLabel = entry.contains(':') ? entry.substring(entry.indexOf(':') + 1).trim() : entry;
                return InputChip(
                  label: Text(shortLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
                  backgroundColor: color.withValues(alpha: 0.1),
                  side: BorderSide.none,
                  deleteIconColor: color,
                  onDeleted: onRemove == null ? null : () => onRemove!(entry),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _ChipList extends StatelessWidget {
  final List<String> items;
  final Color color;
  final String emptyText;
  const _ChipList({required this.items, required this.color, required this.emptyText});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text(emptyText, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600));
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items
          .map((item) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)), child: Text(item, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color))))
          .toList(),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final int animateKey;

  const _MetricTile({
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
    this.animateKey = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: color.withValues(alpha: 0.25))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 22)),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (child, anim) => ScaleTransition(scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack), child: child),
              child: Text(
                value,
                key: ValueKey('$value-$animateKey'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ],
          ],
        ),
      ),
    );
  }
}