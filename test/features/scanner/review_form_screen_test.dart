import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/models/food.dart';
import 'package:nutristack/features/scanner/models/parse_result.dart';
import 'package:nutristack/features/scanner/review_form_screen.dart';

import '../foods/_helpers.dart';

ParseResult _result({
  Map<String, String> fields = const {
    'name': 'Greek Yogurt',
    'serving_size_amount': '1',
    'serving_size_unit': 'cup',
    'calories': '170',
    'total_fat_g': '8',
    'total_carbs_g': '12',
    'protein_g': '22',
    'sodium_mg': '75',
    'added_sugars_g': '4.5',
  },
  Map<String, double> confidences = const {
    'name': 0.9,
    'serving_size_amount': 0.9,
    'serving_size_unit': 0.9,
    'calories': 0.9,
    'total_fat_g': 0.9,
    'total_carbs_g': 0.9,
    'protein_g': 0.9,
    'sodium_mg': 0.9,
    'added_sugars_g': 0.4, // low — should trigger inline error
  },
  double overall = 0.94,
}) =>
    ParseResult(
      fields: fields,
      confidences: confidences,
      overallConfidence: overall,
      rawText: '',
      format: LabelFormat.modernUS,
      parseSucceeded: true,
    );

Future<void> _enter(WidgetTester tester, String id, String text) async {
  final wrapper = find.byKey(ValueKey<String>('field-$id'));
  expect(wrapper, findsOneWidget, reason: 'expected NSField for id "$id"');
  final tf = find.descendant(of: wrapper, matching: find.byType(TextField));
  await tester.enterText(tf, text);
}

void main() {
  testWidgets('prefills fields from parseResult.fields', (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: ReviewFormScreen(parseResult: _result()), repo: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('170'), findsOneWidget); // calories
    expect(find.text('Greek Yogurt'), findsOneWidget); // name
    expect(find.text('22'), findsOneWidget); // protein
  });

  testWidgets('omitted parser fields render empty controllers',
      (tester) async {
    final repo = makeRepo();
    final r = _result(
      fields: const {
        'name': 'Greek Yogurt',
        'serving_size_amount': '1',
        'serving_size_unit': 'cup',
        'calories': '100',
        'total_fat_g': '0',
        'total_carbs_g': '0',
        'protein_g': '0',
        'sodium_mg': '0',
        // No iron / vitamin / etc.
      },
      confidences: const {},
    );
    await tester.pumpWidget(
      wrapApp(child: ReviewFormScreen(parseResult: r), repo: repo),
    );
    await tester.pumpAndSettle();
    // Iron field should be empty.
    final ironField = find.byKey(const ValueKey<String>('field-iron_mg'));
    expect(ironField, findsOneWidget);
    final ironTf = find.descendant(of: ironField, matching: find.byType(TextField));
    expect(tester.widget<TextField>(ironTf).controller!.text, '');
  });

  testWidgets('low-confidence fields show "Low OCR confidence" error on entry',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: ReviewFormScreen(parseResult: _result()), repo: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('Low OCR confidence · check the label'), findsOneWidget);
  });

  testWidgets('typing into a low-confidence field clears its inline error',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: ReviewFormScreen(parseResult: _result()), repo: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('Low OCR confidence · check the label'), findsOneWidget);

    await _enter(tester, 'added_sugars_g', '5');
    await tester.pumpAndSettle();
    expect(find.text('Low OCR confidence · check the label'), findsNothing);
  });

  testWidgets(
      'Save calls repo.create with source = scanLabel and ocr_confidence = '
      'overallConfidence', (tester) async {
    final repo = makeRepo(
      clock: () => DateTime.parse('2026-05-06T00:00:00.000Z'),
    );
    await tester.pumpWidget(
      wrapApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReviewFormScreen(parseResult: _result()),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        repo: repo,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final list = await repo.list();
    expect(list.length, 1);
    expect(list.first.source, FoodSource.scanLabel);
    expect(list.first.ocrConfidence, 0.94);
    expect(list.first.calories, 170);
  });

  testWidgets('Save returns the user to the launching Foods screen',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            appBar: AppBar(title: const Text('Foods')),
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (sctx) => Scaffold(
                      appBar: AppBar(title: const Text('Scanner')),
                      body: Center(
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.of(sctx).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => ReviewFormScreen(
                                parseResult: _result(),
                              ),
                            ),
                          ),
                          child: const Text('to-review'),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        repo: repo,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('to-review'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Foods'), findsOneWidget);
    expect(find.byType(ReviewFormScreen), findsNothing);
  });

  testWidgets(
      'Save invokes onFoodCreated with the created Food when the callback '
      'is set, then pops', (tester) async {
    final repo = makeRepo(
      clock: () => DateTime.parse('2026-05-06T00:00:00.000Z'),
    );
    Food? captured;
    await tester.pumpWidget(
      wrapApp(
        child: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReviewFormScreen(
                    parseResult: _result(),
                    onFoodCreated: (f) => captured = f,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
        repo: repo,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.name, 'Greek Yogurt');
    expect(captured!.source, FoodSource.scanLabel);
    expect(find.byType(ReviewFormScreen), findsNothing);
  });

  testWidgets(
      'validation still applies — clearing a required prefilled field then '
      'tapping Save shows "Required" and does not call repo.create',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: ReviewFormScreen(parseResult: _result()), repo: repo),
    );
    await tester.pumpAndSettle();

    await _enter(tester, 'calories', '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsAtLeastNWidgets(1));
    final list = await repo.list();
    expect(list, isEmpty);
  });
}

