import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/foods/food_detail_screen.dart';
import 'package:nutristack/features/foods/food_form_screen.dart';

import '_helpers.dart';

void main() {
  testWidgets('renders display name, brand+serving subtitle, container count',
      (tester) async {
    final repo = makeRepo(
      seed: [
        {
          'id': 1,
          'user_id': 1,
          'name': 'Greek Yogurt',
          'brand': 'Chobani',
          'serving_size_amount': 1,
          'serving_size_unit': 'cup',
          'description': null,
          'servings_per_container': 4,
          'calories': 110,
          'total_fat_g': 0,
          'total_carbs_g': 12,
          'protein_g': 18,
          'sodium_mg': 75,
          'calories_from_fat': null,
          'saturated_fat_g': null,
          'trans_fat_g': null,
          'polyunsaturated_fat_g': null,
          'monounsaturated_fat_g': null,
          'fiber_g': null,
          'total_sugars_g': null,
          'added_sugars_g': null,
          'sugar_alcohols_g': null,
          'cholesterol_mg': null,
          'potassium_mg': null,
          'vitamin_d_mcg': null,
          'calcium_mg': null,
          'iron_mg': null,
          'vitamin_a_mcg': null,
          'vitamin_c_mg': null,
          'source': 'manual',
          'ocr_confidence': null,
          'created_at': '2026-04-26T00:00:00.000Z',
          'updated_at': '2026-04-26T00:00:00.000Z',
        },
      ],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    // Display name appears twice (header + body).
    expect(find.text('Greek Yogurt'), findsWidgets);
    expect(find.text('Chobani · 1 cup · 4 per container'), findsOneWidget);
  });

  testWidgets('renders Scanned · 94% chip for scan_label food',
      (tester) async {
    final repo = makeRepo(
      seed: [
        seedJson(
          id: 1,
          name: 'Snack Bar',
          source: 'scan_label',
          ocrConfidence: 0.94,
        ),
      ],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scanned · 94%'), findsOneWidget);
    expect(find.text('Manual entry'), findsNothing);
  });

  testWidgets('renders Manual entry chip for manual food', (tester) async {
    final repo = makeRepo(
      seed: [seedJson(id: 1, name: 'Egg')],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manual entry'), findsOneWidget);
  });

  testWidgets('common FDA rows render with em-dash when null', (tester) async {
    final repo = makeRepo(
      seed: [seedJson(id: 1, name: 'Plain')],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Fat'), findsOneWidget);
    expect(find.text('Saturated Fat'), findsOneWidget);
    expect(find.text('Trans Fat'), findsOneWidget);
    expect(find.text('Cholesterol'), findsOneWidget);
    expect(find.text('Sodium'), findsOneWidget);
    expect(find.text('Total Carbohydrate'), findsOneWidget);
    expect(find.text('Dietary Fiber'), findsOneWidget);
    expect(find.text('Total Sugars'), findsOneWidget);
    expect(find.text('Added Sugars'), findsOneWidget);
    expect(find.text('Protein'), findsOneWidget);
    expect(find.text('Vitamin D'), findsOneWidget);
    expect(find.text('Calcium'), findsOneWidget);
    expect(find.text('Iron'), findsOneWidget);
    expect(find.text('Potassium'), findsOneWidget);

    // Em-dash on at least one common-row null value
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('uncommon rows are omitted when their value is null',
      (tester) async {
    final repo = makeRepo(
      seed: [seedJson(id: 1, name: 'Plain')],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Polyunsaturated Fat'), findsNothing);
    expect(find.text('Monounsaturated Fat'), findsNothing);
    expect(find.text('Sugar Alcohols'), findsNothing);
    expect(find.text('Vitamin A'), findsNothing);
    expect(find.text('Vitamin C'), findsNothing);
  });

  testWidgets('uncommon rows render when their value is set', (tester) async {
    final repo = makeRepo(
      seed: [
        seedJson(
          id: 1,
          name: 'Loaded',
          polyunsaturatedFatG: 1.5,
          vitaminAMcg: 25,
        ),
      ],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Polyunsaturated Fat'), findsOneWidget);
    expect(find.text('Vitamin A'), findsOneWidget);
  });

  testWidgets('pencil icon pushes the edit form pre-filled', (tester) async {
    final repo = makeRepo(
      seed: [seedJson(id: 1, name: 'Greek Yogurt', brand: 'Chobani')],
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodDetailScreen(foodId: 1), repo: repo),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    expect(find.byType(FoodFormScreen), findsOneWidget);
    expect(find.text('Edit food'), findsOneWidget);
    // Form should be pre-filled with the existing name.
    expect(find.widgetWithText(TextField, 'Greek Yogurt'), findsOneWidget);
  });
}
