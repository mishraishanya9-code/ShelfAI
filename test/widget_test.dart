import 'package:flutter_test/flutter_test.dart';
import 'package:shelflife_meal_planner_dev/main.dart';

void main() {
  testWidgets('ShelfLifeApp loads with Meal Planner tab',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ShelfLifeApp());

    expect(find.text('Meal Planner'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
  });
}