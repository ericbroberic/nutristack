import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/data/models/meal.dart';

import '../features/meals/_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('list returns empty when seed is empty', () async {
    final repo = makeMealsRepo();
    expect(await repo.list(), isEmpty);
  });

  test('create assigns id, position, timestamps', () async {
    final clockTime = DateTime.parse('2026-05-01T00:00:00.000Z');
    final repo = makeMealsRepo(clock: () => clockTime);
    final created = await repo.create(
      name: 'Breakfast',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 0.5),
      ],
    );
    expect(created.id, 1);
    expect(created.createdAt, clockTime);
    expect(created.updatedAt, clockTime);
    expect(created.components.length, 2);
    expect(created.components[0].position, 0);
    expect(created.components[1].position, 1);
    expect(created.components[0].foodId, 1);
    expect(created.components[1].foodId, 2);
    expect(created.components[0].mealId, 1);
  });

  test('create returns components ordered by supplied list', () async {
    final repo = makeMealsRepo();
    final created = await repo.create(
      name: 'Lunch',
      components: const [
        MealComponentDraft(foodId: 7, servingMultiplier: 2),
        MealComponentDraft(foodId: 3, servingMultiplier: 1),
        MealComponentDraft(foodId: 5, servingMultiplier: 0.25),
      ],
    );
    final ids = created.components.map((c) => c.foodId).toList();
    expect(ids, [7, 3, 5]);
  });

  test('update replaces components and bumps updated_at', () async {
    var clock = DateTime.parse('2026-05-01T00:00:00.000Z');
    final repo = makeMealsRepo(clock: () => clock);
    final m = await repo.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );
    clock = DateTime.parse('2026-05-02T00:00:00.000Z');
    final updated = await repo.update(
      m,
      components: const [
        MealComponentDraft(foodId: 2, servingMultiplier: 1.5),
        MealComponentDraft(foodId: 3, servingMultiplier: 0.5),
      ],
    );
    expect(updated.updatedAt, clock);
    expect(updated.components.map((c) => c.foodId).toList(), [2, 3]);
  });

  test('update preserves a component id when its foodId stays the same',
      () async {
    final repo = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final m = await repo.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );
    final originalId1 = m.components[0].id;
    final originalId2 = m.components[1].id;
    final updated = await repo.update(
      m,
      components: const [
        MealComponentDraft(foodId: 2, servingMultiplier: 2),
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 3, servingMultiplier: 1),
      ],
    );
    final byFoodId = {for (final c in updated.components) c.foodId: c};
    expect(byFoodId[1]!.id, originalId1);
    expect(byFoodId[2]!.id, originalId2);
    expect(byFoodId[3]!.id, isNot(originalId1));
    expect(byFoodId[3]!.id, isNot(originalId2));
  });

  test('update reassigns positions to match supplied order', () async {
    final repo = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final m = await repo.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );
    final updated = await repo.update(
      m,
      components: const [
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );
    expect(updated.components[0].foodId, 2);
    expect(updated.components[0].position, 0);
    expect(updated.components[1].foodId, 1);
    expect(updated.components[1].position, 1);
  });

  test('delete removes the meal', () async {
    final repo = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final m = await repo.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );
    await repo.delete(m.id);
    expect(await repo.list(), isEmpty);
  });

  test('watch broadcasts after create/update/delete', () async {
    final repo = makeMealsRepo(
      clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
    );
    final received = <int>[];
    final sub = repo.watch().listen((meals) => received.add(meals.length));
    await pumpEventQueue();

    final m = await repo.create(
      name: 'M',
      components: const [
        MealComponentDraft(foodId: 1, servingMultiplier: 1),
      ],
    );
    await pumpEventQueue();
    await repo.update(
      m,
      components: const [
        MealComponentDraft(foodId: 2, servingMultiplier: 1),
      ],
    );
    await pumpEventQueue();
    await repo.delete(m.id);
    await pumpEventQueue();

    expect(received, containsAllInOrder(<int>[0, 1, 1, 0]));
    await sub.cancel();
  });

  test('getById returns null for missing id', () async {
    final repo = makeMealsRepo();
    expect(await repo.getById(999), isNull);
  });

  test('list sorted updatedAt-desc on read', () async {
    final repo = makeMealsRepo(
      seed: [
        seedMealJson(
          id: 1,
          name: 'Older',
          components: const [],
          updatedAt: '2026-04-20T00:00:00.000Z',
        ),
        seedMealJson(
          id: 2,
          name: 'Newer',
          components: const [],
          updatedAt: '2026-04-25T00:00:00.000Z',
        ),
      ],
    );
    final list = await repo.list();
    expect(list.first.name, 'Newer');
    expect(list.last.name, 'Older');
  });

  test('Meal.fromJson round-trip', () {
    final j = seedMealJson(
      id: 5,
      name: 'Round',
      components: [
        seedComponentJson(id: 1, mealId: 5, foodId: 9, position: 0),
      ],
    );
    final m = Meal.fromJson(j);
    expect(m.id, 5);
    expect(m.components.first.foodId, 9);
    expect(m.toJson()['name'], 'Round');
  });
}
