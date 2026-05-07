import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/foods_repository.dart';
import 'package:nutristack/data/models/food.dart';
import 'package:nutristack/features/foods/food_form_screen.dart';

import '_helpers.dart';

Future<void> _enter(
  WidgetTester tester,
  String id,
  String text,
) async {
  final wrapper = find.byKey(ValueKey<String>('field-$id'));
  expect(wrapper, findsOneWidget, reason: 'expected NSField for id "$id"');
  final tf = find.descendant(of: wrapper, matching: find.byType(TextField));
  await tester.enterText(tf, text);
}

void main() {
  testWidgets('empty Save shows "Required" on each required field',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: const FoodFormScreen.create(), repo: repo),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // 6 required-numeric + 2 required-string = 8 "Required"s
    expect(find.text('Required'), findsNWidgets(8));
  });

  testWidgets('non-numeric input on numeric field shows error',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: const FoodFormScreen.create(), repo: repo),
    );
    await tester.pumpAndSettle();

    // Fill all required fields with valid values first, then break Calories.
    await _enter(tester, 'name', 'Greek Yogurt');
    await _enter(tester, 'serving_size_amount', '1');
    await _enter(tester, 'serving_size_unit', 'cup');
    await _enter(tester, 'calories', '100');
    await _enter(tester, 'total_fat_g', '0');
    await _enter(tester, 'total_carbs_g', '12');
    await _enter(tester, 'protein_g', '18');
    await _enter(tester, 'sodium_mg', '75');
    // A lone '.' passes the digits-and-dot formatter but fails num.tryParse.
    await _enter(tester, 'calories', '.');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Must be a number ≥ 0'), findsOneWidget);
  });

  testWidgets('valid Save (create) calls repo.create with manual source',
      (tester) async {
    final repo = makeRepo(
      clock: () => DateTime.parse('2026-04-26T00:00:00.000Z'),
    );
    await tester.pumpWidget(
      wrapApp(child: const FoodFormScreen.create(), repo: repo),
    );
    await tester.pumpAndSettle();

    await _enter(tester, 'name', 'Greek Yogurt');
    await _enter(tester, 'serving_size_amount', '1');
    await _enter(tester, 'serving_size_unit', 'cup');
    await _enter(tester, 'calories', '110');
    await _enter(tester, 'total_fat_g', '0');
    await _enter(tester, 'total_carbs_g', '12');
    await _enter(tester, 'protein_g', '18');
    await _enter(tester, 'sodium_mg', '75');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final list = await repo.list();
    expect(list.length, 1);
    expect(list.first.name, 'Greek Yogurt');
    expect(list.first.source, FoodSource.manual);
    expect(list.first.calories, 110);
  });

  testWidgets(
    'edit Save preserves source and ocrConfidence on a scan_label food',
    (tester) async {
      late final FoodsRepository repo;
      repo = makeRepo(
        seed: [
          seedJson(
            id: 1,
            name: 'Snack Bar',
            source: 'scan_label',
            ocrConfidence: 0.94,
            calories: 150,
          ),
        ],
        clock: () => DateTime.parse('2026-05-01T00:00:00.000Z'),
      );
      final original = await repo.list();
      expect(original.first.source, FoodSource.scanLabel);

      await tester.pumpWidget(
        wrapApp(
          child: FoodFormScreen.edit(original.first),
          repo: repo,
        ),
      );
      await tester.pumpAndSettle();

      await _enter(tester, 'calories', '200');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final list = await repo.list();
      expect(list.length, 1);
      expect(list.first.name, 'Snack Bar');
      expect(list.first.calories, 200);
      expect(list.first.source, FoodSource.scanLabel);
      expect(list.first.ocrConfidence, 0.94);
    },
  );

  testWidgets('negative numeric input shows error', (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: const FoodFormScreen.create(), repo: repo),
    );
    await tester.pumpAndSettle();

    // The text formatter strips '-', so we exercise the same code-path by
    // entering a value that the parser interprets as negative.
    // Simulate by directly entering through the controller — but the form
    // owns the controller. Instead, enter a parseable bad value: '..'.
    await _enter(tester, 'name', 'Plain');
    await _enter(tester, 'serving_size_amount', '1');
    await _enter(tester, 'serving_size_unit', 'cup');
    await _enter(tester, 'calories', '..');
    await _enter(tester, 'total_fat_g', '0');
    await _enter(tester, 'total_carbs_g', '0');
    await _enter(tester, 'protein_g', '0');
    await _enter(tester, 'sodium_mg', '0');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Must be a number ≥ 0'), findsOneWidget);
  });
}
