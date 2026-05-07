import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/models/food.dart';
import 'package:nutristack/data/models/meal.dart';
import 'package:nutristack/features/meals/services/meal_totals.dart';

import '../_helpers.dart';

MealComponentWithFood pair({
  required int id,
  required int foodId,
  required num multiplier,
  required Food? food,
}) =>
    MealComponentWithFood(
      component: MealComponent(
        id: id,
        mealId: 1,
        foodId: foodId,
        servingMultiplier: multiplier,
        position: 0,
      ),
      food: food,
    );

void main() {
  test('zero is all-zero', () {
    final z = MealTotals.zero();
    expect(z.kcal, 0);
    expect(z.proteinG, 0);
    expect(z.totalCarbsG, 0);
    expect(z.totalFatG, 0);
    expect(z.fiberG, 0);
  });

  test('compute sums kcal across components', () {
    final f = sampleFood(id: 1, calories: 100);
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f),
      pair(id: 2, foodId: 1, multiplier: 2.0, food: f),
    ]);
    expect(totals.kcal, 300);
    expect(totals.kcalRounded, 300);
  });

  test('compute applies multiplier to all numeric fields', () {
    final f = sampleFood(
      id: 1,
      calories: 100,
      totalFatG: 5,
      totalCarbsG: 20,
      proteinG: 10,
      sodiumMg: 100,
    );
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 2.0, food: f),
    ]);
    expect(totals.kcal, 200);
    expect(totals.totalFatG, 10);
    expect(totals.totalCarbsG, 40);
    expect(totals.proteinG, 20);
    expect(totals.sodiumMg, 200);
  });

  test('compute treats null Food fields as 0', () {
    final f = sampleFood(id: 1, calories: 100, fiberG: null);
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f),
    ]);
    expect(totals.fiberG, 0);
  });

  test('compute treats missing-food components as 0', () {
    final f = sampleFood(id: 1, calories: 100);
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f),
      pair(id: 2, foodId: 99, multiplier: 1.0, food: null),
    ]);
    expect(totals.kcal, 100);
  });

  test('compute fractional multiplier rounds correctly downstream', () {
    final f = sampleFood(id: 1, calories: 100);
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 0.25, food: f),
    ]);
    expect(totals.kcal, 25);
    expect(totals.kcalRounded, 25);
  });

  test('compute is associative regardless of input order', () {
    final f1 = sampleFood(id: 1, calories: 100, proteinG: 5);
    final f2 = sampleFood(id: 2, calories: 80, proteinG: 3);
    final t1 = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f1),
      pair(id: 2, foodId: 2, multiplier: 1.0, food: f2),
    ]);
    final t2 = MealTotals.compute([
      pair(id: 2, foodId: 2, multiplier: 1.0, food: f2),
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f1),
    ]);
    expect(t1.kcal, t2.kcal);
    expect(t1.proteinG, t2.proteinG);
  });

  test('kcalRounded uses banker-style rounding via Dart .round', () {
    final f = sampleFood(id: 1, calories: 199.5);
    final totals = MealTotals.compute([
      pair(id: 1, foodId: 1, multiplier: 1.0, food: f),
    ]);
    expect(totals.kcalRounded, 200);
  });
}
