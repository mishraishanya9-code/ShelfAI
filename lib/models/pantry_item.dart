class PantryItem {
  final String name;
  final double qtyGrams;
  final int daysLeft;

  PantryItem({
    required this.name,
    required this.qtyGrams,
    required this.daysLeft,
  });

  PantryItem copyWith({
    String? name,
    double? qtyGrams,
    int? daysLeft,
  }) {
    return PantryItem(
      name: name ?? this.name,
      qtyGrams: qtyGrams ?? this.qtyGrams,
      daysLeft: daysLeft ?? this.daysLeft,
    );
  }
}