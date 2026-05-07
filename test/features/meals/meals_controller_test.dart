import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/foods_repository.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/features/meals/meals_controller.dart';

import '_helpers.dart';

ProviderContainer makeContainer({
  required FoodsRepository foods,
  required MealsRepository meals,
}) =>
    ProviderContainer(
      overrides: [
        foodsRepositoryProvider.overrideWithValue(foods),
        mealsRepositoryProvider.overrideWithValue(meals),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mealsWithFoodsProvider joins foods by id', () async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 1, name: 'A', calories: 100),
        seedFoodJson(id: 2, name: 'B', calories: 200),
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );
    final c = makeContainer(foods: foods, meals: meals);
    addTearDown(c.dispose);

    // Pump until both providers have data.
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
      final v = c.read(mealsWithFoodsProvider);
      if (v.hasValue && v.value!.isNotEmpty) break;
    }
    final result = c.read(mealsWithFoodsProvider).value!;
    expect(result.length, 1);
    expect(result.first.components.length, 2);
    expect(result.first.components[0].food?.name, 'A');
    expect(result.first.components[1].food?.name, 'B');
  });

  test('mealsWithFoodsProvider tolerates missing food', () async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 1, name: 'A', calories: 100),
      ],
    );
    final meals = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    await meals.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 99, servingMultiplier: 1),
      ],
    );
    final c = makeContainer(foods: foods, meals: meals);
    addTearDown(c.dispose);

    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
      final v = c.read(mealsWithFoodsProvider);
      if (v.hasValue && v.value!.isNotEmpty) break;
    }
    final result = c.read(mealsWithFoodsProvider).value!;
    expect(result.first.components.first.food, isNull);
  });
}
