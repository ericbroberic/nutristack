import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/meals/food_picker_screen.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '_helpers.dart';

void main() {
  testWidgets('tapping a row pops with the food id', (tester) async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 11, name: 'Banana'),
        seedFoodJson(id: 22, name: 'Almonds'),
      ],
    );
    final meals = makeMealsRepo();
    FoodPickerResult? popped;
    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                popped = await Navigator.of(ctx).push<FoodPickerResult>(
                  MaterialPageRoute(builder: (_) => const FoodPickerScreen()),
                );
              },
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

    await tester.tap(find.text('Almonds'));
    await tester.pumpAndSettle();

    expect(popped, isNotNull);
    expect(popped!.foodId, 22);
    expect(popped!.scanRequested, isFalse);
  });

  testWidgets('search filters by name and brand', (tester) async {
    final foods = makeFoodsRepo(
      seed: [
        seedFoodJson(id: 1, name: 'Banana', brand: 'Chiquita'),
        seedFoodJson(id: 2, name: 'Almonds', brand: 'Blue Diamond'),
        seedFoodJson(id: 3, name: 'Yogurt', brand: 'Chobani'),
      ],
    );
    final meals = makeMealsRepo();
    await tester.pumpWidget(
      wrapMealsApp(
        child: const FoodPickerScreen(),
        foodsRepo: foods,
        mealsRepo: meals,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'CHO');
    await tester.pumpAndSettle();
    expect(find.text('Yogurt'), findsOneWidget);
    expect(find.text('Banana'), findsNothing);
    expect(find.text('Almonds'), findsNothing);
  });

  testWidgets('cancel pops with null', (tester) async {
    final foods = makeFoodsRepo(
      seed: [seedFoodJson(id: 1, name: 'Banana')],
    );
    final meals = makeMealsRepo();
    FoodPickerResult? popped = const FoodPickerResult.scan(); // sentinel
    bool didPop = false;
    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                popped = await Navigator.of(ctx).push<FoodPickerResult>(
                  MaterialPageRoute(builder: (_) => const FoodPickerScreen()),
                );
                didPop = true;
              },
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

    await tester.tap(find.byIcon(PhosphorIconsRegular.x));
    await tester.pumpAndSettle();

    expect(didPop, isTrue);
    expect(popped, isNull);
  });

  testWidgets('empty state offers Scan a label which pops with scan sentinel',
      (tester) async {
    final foods = makeFoodsRepo();
    final meals = makeMealsRepo();
    FoodPickerResult? popped;
    await tester.pumpWidget(
      wrapMealsApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                popped = await Navigator.of(ctx).push<FoodPickerResult>(
                  MaterialPageRoute(builder: (_) => const FoodPickerScreen()),
                );
              },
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

    expect(find.text('No foods yet.'), findsOneWidget);
    expect(find.text('Add one from the Foods tab.'), findsOneWidget);
    await tester.tap(find.text('Scan a label'));
    await tester.pumpAndSettle();

    expect(popped, isNotNull);
    expect(popped!.scanRequested, isTrue);
    expect(popped!.foodId, isNull);
  });
}
