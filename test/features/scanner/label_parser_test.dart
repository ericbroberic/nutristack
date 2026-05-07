import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/scanner/models/parse_result.dart';
import 'package:nutristack/features/scanner/services/label_parser.dart';

Future<String> _fixture(String name) async {
  final f = File('test/fixtures/scanner/$name');
  return f.readAsString();
}

void main() {
  const parser = LabelParser();

  test('parses modern Chobani fixture', () async {
    final text = await _fixture('modern_chobani.txt');
    final r = parser.parse(text);

    expect(r.parseSucceeded, isTrue);
    expect(r.format, LabelFormat.modernUS);

    expect(r.fields['calories'], '80');
    expect(r.fields['total_fat_g'], '0');
    expect(r.fields['total_carbs_g'], '6');
    expect(r.fields['protein_g'], '14');
    expect(r.fields['sodium_mg'], '50');
    expect(r.fields['serving_size_amount'], '1');
    expect(r.fields['serving_size_unit'], 'container');

    expect(r.fields['saturated_fat_g'], '0');
    expect(r.fields['trans_fat_g'], '0');
    expect(r.fields['cholesterol_mg'], '5');
    expect(r.fields['fiber_g'], '0');
    expect(r.fields['total_sugars_g'], '4');
    expect(r.fields['added_sugars_g'], '0');
    expect(r.fields['vitamin_d_mcg'], '0');
    expect(r.fields['calcium_mg'], '150');
    expect(r.fields['iron_mg'], '0');
    expect(r.fields['potassium_mg'], '190');

    expect(r.overallConfidence, greaterThan(0.85));
  });

  test('parses pre-2016 Skippy fixture', () async {
    final text = await _fixture('pre2016_skippy.txt');
    final r = parser.parse(text);

    expect(r.format, LabelFormat.pre2016US);
    expect(r.parseSucceeded, isTrue);
    expect(r.fields['calories'], '190');
    expect(r.fields['calories_from_fat'], '140');
    expect(r.fields.containsKey('added_sugars_g'), isFalse);
    expect(r.fields.containsKey('vitamin_d_mcg'), isFalse);
    expect(r.fields['serving_size_amount'], '2');
    expect(r.fields['serving_size_unit'], 'tbsp');
  });

  test('parses Progresso fixture with all indented sub-rows', () async {
    final text = await _fixture('modern_progresso.txt');
    final r = parser.parse(text);

    expect(r.parseSucceeded, isTrue);
    expect(r.fields['saturated_fat_g'], '0.5');
    expect(r.fields['trans_fat_g'], '0');
    expect(r.fields['polyunsaturated_fat_g'], '0.5');
    expect(r.fields['monounsaturated_fat_g'], '0.5');
    expect(r.fields['cholesterol_mg'], '25');
    expect(r.fields['fiber_g'], '2');
    expect(r.fields['serving_size_unit'], 'cup');
  });

  test('garbled fixture flags low confidence on the broken field', () async {
    final text = await _fixture('noise_garbled.txt');
    final r = parser.parse(text, blockConfidences: {'protein 22g': 0.4});

    expect(r.parseSucceeded, isTrue);
    expect(r.fields['protein_g'], '22');
    expect(r.confidences['protein_g']!, lessThanOrEqualTo(0.5));
    expect(r.confidences['protein_g']!, lessThan(kLowConfidenceThreshold));
    // Adjacent fields stay at full conf.
    expect(r.confidences['calories']!, greaterThanOrEqualTo(0.85));
    expect(r.confidences['total_fat_g']!, greaterThanOrEqualTo(0.85));
  });

  test('unrelated text returns parseSucceeded: false', () async {
    final text = await _fixture('noise_unrelated.txt');
    final r = parser.parse(text);
    expect(r.parseSucceeded, isFalse);
  });

  test('requires kcal/g/mg unit where expected', () {
    const ocr = '''
Calories 100
Total Fat 8
Total Carbohydrate 20g
Protein 5g
Sodium 5mg
Serving Size 1 cup
''';
    final r = parser.parse(ocr);
    expect(r.fields['total_fat_g'], '8');
    // The penalty (-0.15) drops confidence below the unit-present baseline.
    expect(r.confidences['total_fat_g']!, lessThan(0.86));
    // Sodium has the unit, so it's the baseline.
    expect(r.confidences['sodium_mg']!, greaterThan(0.86));
  });

  test('ignores percent-DV column when present', () {
    const ocr = '''
Serving Size 1 cup
Calories 100
Total Fat 8g 10%
Total Carbohydrate 12g
Protein 5g
Sodium 5mg
''';
    final r = parser.parse(ocr);
    expect(r.fields['total_fat_g'], '8');
    // Confidence on a "Ng N%" line should NOT be penalized for ambiguity —
    // the % token is filtered out of the significant-number count.
    expect(r.confidences['total_fat_g']!, greaterThanOrEqualTo(0.85));
  });

  test('serving size pair extracts amount + unit from "1 cup (240ml)"', () {
    const ocr = '''
Serving Size 1 cup (240ml)
Calories 100
Total Fat 1g
Total Carbohydrate 5g
Protein 2g
Sodium 5mg
''';
    final r = parser.parse(ocr);
    expect(r.fields['serving_size_amount'], '1');
    expect(r.fields['serving_size_unit'], 'cup');
  });

  test('name and brand are never set even when present in OCR text', () async {
    final text = '''
CHOBANI
Greek Yogurt Plain
${await _fixture('modern_chobani.txt')}
''';
    final r = parser.parse(text);
    expect(r.fields.containsKey('name'), isFalse);
    expect(r.fields.containsKey('brand'), isFalse);
  });

  test(
      'overall confidence is mean of required-field confidences only — '
      'low-confidence optional micros do not drag it down', () {
    const ocr = '''
Serving Size 1 cup
Calories 100
Total Fat 1g
Total Carbohydrate 5g
Protein 2g
Sodium 5mg
Iron 0.5mg
''';
    // Overrride iron's block confidence to a low value; required fields keep
    // the default block conf.
    final r = parser.parse(ocr, blockConfidences: {'iron 0.5mg': 0.1});
    expect(r.confidences['iron_mg']!, closeTo(0.1, 0.001));
    // Iron is not in the required set, so the overall mean stays well above
    // the iron-driven floor.
    expect(r.overallConfidence, greaterThan(0.85));
  });
}
