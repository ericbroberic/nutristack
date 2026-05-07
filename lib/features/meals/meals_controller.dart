import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/meals_repository.dart';
import '../../data/models/food.dart';
import '../../data/models/meal.dart';
import '../foods/foods_controller.dart';
import 'services/meal_totals.dart';

final mealsListProvider = StreamProvider<List<Meal>>((ref) {
  final repo = ref.watch(mealsRepositoryProvider);
  return repo.watch();
});

class MealWithFoods {
  const MealWithFoods({required this.meal, required this.components});

  final Meal meal;
  final List<MealComponentWithFood> components;
}

/// Joins each meal with the resolved Food rows for its components. Null food
/// means the underlying Food was deleted; the UI surfaces this as a
/// "Missing food" placeholder and totals exclude the row.
final mealsWithFoodsProvider =
    Provider<AsyncValue<List<MealWithFoods>>>((ref) {
  final mealsAsync = ref.watch(mealsListProvider);
  final foodsAsync = ref.watch(foodsListProvider);
  return mealsAsync.whenData((meals) {
    final foods = foodsAsync.valueOrNull ?? const <Food>[];
    final byId = {for (final f in foods) f.id: f};
    return meals.map((m) {
      final pairs = m.components
          .map(
            (c) => MealComponentWithFood(
              component: c,
              food: byId[c.foodId],
            ),
          )
          .toList(growable: false);
      return MealWithFoods(meal: m, components: pairs);
    }).toList(growable: false);
  });
});
