import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/models/food.dart';

Map<String, dynamic> _fullJson() => {
      'id': 7,
      'user_id': 2,
      'name': 'Greek Yogurt',
      'brand': 'Chobani',
      'serving_size_amount': 1,
      'serving_size_unit': 'cup',
      'description': '1 patty (113g)',
      'servings_per_container': 4,
      'calories': 200,
      'total_fat_g': 8,
      'total_carbs_g': 12,
      'protein_g': 18,
      'sodium_mg': 75,
      'calories_from_fat': 70,
      'saturated_fat_g': 5,
      'trans_fat_g': 0,
      'polyunsaturated_fat_g': 0.5,
      'monounsaturated_fat_g': 2.5,
      'fiber_g': 1,
      'total_sugars_g': 8,
      'added_sugars_g': 4,
      'sugar_alcohols_g': 0,
      'cholesterol_mg': 25,
      'potassium_mg': 220,
      'vitamin_d_mcg': 2,
      'calcium_mg': 200,
      'iron_mg': 0.4,
      'vitamin_a_mcg': 50,
      'vitamin_c_mg': 1,
      'source': 'scan_label',
      'ocr_confidence': 0.94,
      'created_at': '2026-04-26T12:00:00.000Z',
      'updated_at': '2026-04-26T12:30:00.000Z',
    };

Map<String, dynamic> _minimalJson() => {
      'id': 1,
      'user_id': 1,
      'name': 'Plain Rice',
      'brand': null,
      'serving_size_amount': 0.5,
      'serving_size_unit': 'cup',
      'description': null,
      'servings_per_container': null,
      'calories': 100,
      'total_fat_g': 0,
      'total_carbs_g': 22,
      'protein_g': 2,
      'sodium_mg': 0,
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
    };

void main() {
  test('Food.fromJson round-trips a fully-populated fixture', () {
    final j = _fullJson();
    final food = Food.fromJson(j);
    expect(food.id, 7);
    expect(food.brand, 'Chobani');
    expect(food.servingSizeAmount, 1);
    expect(food.servingSizeUnit, 'cup');
    expect(food.servingsPerContainer, 4);
    expect(food.source, FoodSource.scanLabel);
    expect(food.ocrConfidence, 0.94);
    expect(food.vitaminAMcg, 50);

    final back = food.toJson();
    expect(back['source'], 'scan_label');
    expect(back['servings_per_container'], 4);
    expect(back['ocr_confidence'], 0.94);
    expect(back['vitamin_a_mcg'], 50);
    expect(back['name'], 'Greek Yogurt');
  });

  test('Food.fromJson round-trips a minimal fixture', () {
    final food = Food.fromJson(_minimalJson());
    expect(food.brand, isNull);
    expect(food.description, isNull);
    expect(food.fiberG, isNull);
    expect(food.cholesterolMg, isNull);
    expect(food.source, FoodSource.manual);
    expect(food.ocrConfidence, isNull);

    final back = food.toJson();
    expect(back['fiber_g'], isNull);
    expect(back['cholesterol_mg'], isNull);
    expect(back['ocr_confidence'], isNull);
  });

  test('Food.toJson after copyWith preserves stable output', () {
    final food = Food.fromJson(_fullJson());
    final updated = food.copyWith(calories: 220, fiberG: 3);
    final j = updated.toJson();
    expect(j['calories'], 220);
    expect(j['fiber_g'], 3);
    expect(j['name'], food.name);

    // Sentinel-protected null pass-through: explicit null should overwrite.
    final cleared = food.copyWith(brand: null);
    expect(cleared.brand, isNull);
    final notCleared = food.copyWith();
    expect(notCleared.brand, food.brand);
  });

  test('FoodSource JSON round-trip', () {
    expect(FoodSource.fromJson('manual'), FoodSource.manual);
    expect(FoodSource.fromJson('scan_label'), FoodSource.scanLabel);
    expect(FoodSource.manual.json, 'manual');
    expect(FoodSource.scanLabel.json, 'scan_label');
    expect(() => FoodSource.fromJson('bogus'), throwsFormatException);
  });
}
