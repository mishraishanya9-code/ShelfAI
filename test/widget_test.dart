import 'package:flutter_test/flutter_test.dart';
import 'package:shelflife_meal_planner_dev/main.dart';

void main() {
  testWidgets('ShelfLifeApp loads Recipes and Analytics tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ShelfLifeApp());

    expect(find.text('Recipes'), findsWidgets);
    expect(find.text('Analytics'), findsOneWidget);
  });
}