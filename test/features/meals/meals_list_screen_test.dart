import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/features/meals/meal_builder_screen.dart';
import 'package:nutristack/features/meals/meals_list_screen.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '_helpers.dart';

void main() {
  testWidgets('renders empty state when no meals exist', (tester) async {
    final foods = makeFoodsRepo();
    final meals = makeMealsRepo();
    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealsListScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No meals yet.'), findsOneWidget);
    expect(find.text('Create one to get started.'), findsOneWidget);
  });

  testWidgets('renders one meal card with kcal, count, and macro chips',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(
          id: 1,
          name: 'Banana',
          calories: 100,
          totalFatG: 0,
          totalCarbsG: 25,
          proteinG: 1,
        ),
        seedFoodJson(
          id: 2,
          name: 'Almonds',
          calories: 200,
          totalFatG: 18,
          totalCarbsG: 7,
          proteinG: 7,
        ),
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealsListScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Snack'), findsOneWidget);
    expect(find.text('2 foods'), findsOneWidget);
    expect(find.text('300'), findsOneWidget); // kcal sum
    expect(find.text('P 8g'), findsOneWidget);
    expect(find.text('C 32g'), findsOneWidget);
    expect(find.text('F 18g'), findsOneWidget);
  });

  testWidgets('tapping plus icon pushes MealBuilderScreen.create()',
      (tester) async {
    final foods = makeFoodsRepo();
    final meals = makeMealsRepo();
    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealsListScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(PhosphorIconsRegular.plus));
    await tester.pumpAndSettle();

    expect(find.byType(MealBuilderScreen), findsOneWidget);
    expect(find.text('New meal'), findsOneWidget);
  });

  testWidgets('tapping a card pushes MealBuilderScreen.edit()',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealsListScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Snack'));
    await tester.pumpAndSettle();

    expect(find.byType(MealBuilderScreen), findsOneWidget);
    expect(find.text('Edit meal'), findsOneWidget);
  });

  testWidgets('card kcal updates when underlying food kcal changes',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 2),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealsListScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('200'), findsOneWidget); // 100 × 2

    final original = (await foods.getById(1))!;
    await foods.update(original.copyWith(calories: 150));
    await tester.pumpAndSettle();

    expect(find.text('300'), findsOneWidget); // 150 × 2
    expect(find.text('200'), findsNothing);
  });
}
