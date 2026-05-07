import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/features/meals/meal_builder_screen.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '_helpers.dart';

void main() {
  testWidgets('create mode: empty Save shows SnackBar and does not create',
      (tester) async {
    final foods = makeFoodsRepo();
    final meals = makeMealsRepo();
    await tester.pumpWidget(
      wrapMealsApp(
        child: const MealBuilderScreen.create(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New meal'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter a name for this meal'), findsOneWidget);
    expect(await meals.list(), isEmpty);
  });

  testWidgets(
    'create mode: name-but-no-components Save shows the components SnackBar',
    (tester) async {
      final foods = makeFoodsRepo();
      final meals = makeMealsRepo();
      await tester.pumpWidget(
        wrapMealsApp(
          child: const MealBuilderScreen.create(),
          foodsRepo: foods,
          mealsRepo: meals,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Lunch');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Add at least one food before saving'), findsOneWidget);
      expect(await meals.list(), isEmpty);
    },
  );

  testWidgets('edit mode: pre-fills name and component rows in position order',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 1, name: 'Banana', calories: 100),
        seedFoodJson(id: 2, name: 'Almonds', calories: 200),
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1.0),
        MealComponentDraft(foodId: 2, servingMultiplier: 0.5),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: MealBuilderScreen.edit(mealId: created.id),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit meal'), findsOneWidget);
    expect(find.text('Snack'), findsOneWidget); // in name field
    expect(find.text('Banana'), findsOneWidget);
    expect(find.text('Almonds'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('×0.5'), findsOneWidget);
  });

  testWidgets('multiplier stepper increments by 0.25 and respects min 0.25',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 0.5),
      ],
    );
    await tester.pumpWidget(
      wrapMealsApp(
        child: MealBuilderScreen.edit(mealId: created.id),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('×0.5'), findsOneWidget);

    await tester.tap(find.byIcon(PhosphorIconsRegular.minus));
    await tester.pump();
    expect(find.text('×0.25'), findsOneWidget);

    // Already at min — minus stays at 0.25.
    await tester.tap(find.byIcon(PhosphorIconsRegular.minus), warnIfMissed: false);
    await tester.pump();
    expect(find.text('×0.25'), findsOneWidget);

    await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
    await tester.pump();
    expect(find.text('×0.5'), findsOneWidget);

    await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
    await tester.pump();
    expect(find.text('×0.75'), findsOneWidget);
  });

  testWidgets('removing a component via overflow updates totals immediately',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 1, name: 'Banana', calories: 100),
        seedFoodJson(id: 2, name: 'Almonds', calories: 200),
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );
    await tester.pumpWidget(
      wrapMealsApp(
        child: MealBuilderScreen.edit(mealId: created.id),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('300'), findsOneWidget); // 100 + 200 in totals bar

    await tester.tap(find.byIcon(PhosphorIconsRegular.dotsThree).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Banana'), findsNothing);
    expect(find.text('200'), findsOneWidget); // remaining Almonds in totals
  });

  testWidgets('Save in create mode calls repo.create and pops',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MealBuilderScreen.create(),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Lunch');
    // Append a component directly via the repo path: use the picker.
    // Tap "Add a food" → sheet → "From your foods" → pick Banana.
    await tester.tap(find.text('Add a food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('From your foods'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final list = await meals.list();
    expect(list.length, 1);
    expect(list.first.name, 'Lunch');
    expect(list.first.components.first.foodId, 1);
  });

  testWidgets('Save in edit mode calls repo.update with the same meal id',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    var clock = DateTime.parse('2026-05-01T00:00:00.000Z');
    final meals = makeMealsRepo(clock: () => clock);
    final created = await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => MealBuilderScreen.edit(mealId: created.id),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    clock = DateTime.parse('2026-05-02T00:00:00.000Z');
    await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final list = await meals.list();
    expect(list.length, 1);
    expect(list.first.id, created.id);
    expect(
      list.first.components.first.servingMultiplier,
      1.25,
    );
    expect(list.first.updatedAt, clock);
  });

  testWidgets('discard guard: dirty back tap shows AlertDialog',
      (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana', calories: 100)],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'Snack',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => MealBuilderScreen.edit(mealId: created.id),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Dirty by changing multiplier.
    await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
    await tester.pump();

    // Tap back arrow.
    await tester.tap(find.byIcon(PhosphorIconsRegular.arrowLeft));
    await tester.pumpAndSettle();

    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit meal'), findsOneWidget); // still on builder

    // Try again, this time discard.
    await tester.tap(find.byIcon(PhosphorIconsRegular.arrowLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Edit meal'), findsNothing);
    // The repo still has the original 1.0 multiplier.
    final list = await meals.list();
    expect(list.first.components.first.servingMultiplier, 1);
  });

  testWidgets('missing-food row renders the placeholder and Remove affordance',
      (tester) async {
    final foods = makeFoodsRepo(); // empty — meal references unknown food
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 99, servingMultiplier: 1),
      ],
    );

    await tester.pumpWidget(
      wrapMealsApp(
        child: MealBuilderScreen.edit(mealId: created.id),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Missing food'), findsOneWidget);
    await tester.tap(find.byIcon(PhosphorIconsRegular.dotsThree));
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsOneWidget);
  });

  testWidgets('totals bar reflects live multiplier changes', (tester) async {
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
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final created = await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );
    await tester.pumpWidget(
      wrapMealsApp(
        child: MealBuilderScreen.edit(mealId: created.id),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('100'), findsOneWidget);

    await tester.tap(find.byIcon(PhosphorIconsRegular.plus).first);
    await tester.pump();
    expect(find.text('125'), findsOneWidget);
  });
}
