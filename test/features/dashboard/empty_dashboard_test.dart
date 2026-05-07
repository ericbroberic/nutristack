import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/foods_repository.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/features/dashboard/empty_dashboard.dart';
import 'package:nutristack/features/foods/foods_list_screen.dart';
import 'package:nutristack/features/meals/meals_list_screen.dart';
import 'package:nutristack/theme/ns_theme.dart';

import '../meals/_helpers.dart';

Widget _wrap({
  required FoodsRepository foods,
  required MealsRepository meals,
}) =>
    ProviderScope(
      overrides: [
        foodsRepositoryProvider.overrideWithValue(foods),
        mealsRepositoryProvider.overrideWithValue(meals),
      ],
      child: MaterialApp(
        theme: NSTheme.light(),
        home: const EmptyDashboardScreen(),
      ),
    );

void main() {
  testWidgets('renders both View foods and View meals buttons', (tester) async {
    await tester.pumpWidget(
      _wrap(
        foods: makeFoodsRepo(),
        meals: makeMealsRepo(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('View foods'), findsOneWidget);
    expect(find.text('View meals'), findsOneWidget);
  });

  testWidgets('View meals pushes MealsListScreen', (tester) async {
    await tester.pumpWidget(
      _wrap(
        foods: makeFoodsRepo(),
        meals: makeMealsRepo(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View meals'));
    await tester.pumpAndSettle();
    expect(find.byType(MealsListScreen), findsOneWidget);
    expect(find.byType(FoodsListScreen), findsNothing);
  });
}
