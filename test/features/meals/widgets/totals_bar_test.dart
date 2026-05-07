import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/models/meal.dart';
import 'package:nutristack/features/meals/services/meal_totals.dart';
import 'package:nutristack/features/meals/widgets/totals_bar.dart';
import 'package:nutristack/theme/ns_theme.dart';

import '../_helpers.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: NSTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('renders TOTAL eyebrow, kcal mono number, and three macro chips',
      (tester) async {
    final f = sampleFood(
      id: 1,
      calories: 300,
      totalFatG: 10,
      totalCarbsG: 30,
      proteinG: 20,
    );
    final totals = MealTotals.compute([
      MealComponentWithFood(
        component: const MealComponent(
          id: 1,
          mealId: 1,
          foodId: 1,
          servingMultiplier: 1.0,
          position: 0,
        ),
        food: f,
      ),
    ]);
    await tester.pumpWidget(_wrap(TotalsBar(totals: totals)));
    expect(find.text('TOTAL'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    expect(find.text('KCAL'), findsOneWidget);
    expect(find.text('Protein 20 g'), findsOneWidget);
    expect(find.text('Carbs 30 g'), findsOneWidget);
    expect(find.text('Fats 10 g'), findsOneWidget);
  });

  testWidgets('kcal display rounds via Math.round semantics: 199.5 → 200',
      (tester) async {
    final f = sampleFood(id: 1, calories: 199.5);
    final totals = MealTotals.compute([
      MealComponentWithFood(
        component: const MealComponent(
          id: 1,
          mealId: 1,
          foodId: 1,
          servingMultiplier: 1.0,
          position: 0,
        ),
        food: f,
      ),
    ]);
    await tester.pumpWidget(_wrap(TotalsBar(totals: totals)));
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('chip values are integer grams', (tester) async {
    final f = sampleFood(
      id: 1,
      calories: 100,
      totalFatG: 5.4,
      totalCarbsG: 20.6,
      proteinG: 8.5,
    );
    final totals = MealTotals.compute([
      MealComponentWithFood(
        component: const MealComponent(
          id: 1,
          mealId: 1,
          foodId: 1,
          servingMultiplier: 1.0,
          position: 0,
        ),
        food: f,
      ),
    ]);
    await tester.pumpWidget(_wrap(TotalsBar(totals: totals)));
    expect(find.text('Fats 5 g'), findsOneWidget);
    expect(find.text('Carbs 21 g'), findsOneWidget);
    // 8.5 → 9 with Dart's banker's rounding rule for halves toward even is
    // not in play here — Dart's `round()` rounds halves away from zero.
    expect(find.text('Protein 9 g'), findsOneWidget);
  });
}
