import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutristack/data/foods_repository.dart';
import 'package:nutristack/data/meals_repository.dart';
import 'package:nutristack/data/models/food.dart';
import 'package:nutristack/theme/ns_theme.dart';

class MapBundle extends CachingAssetBundle {
  MapBundle(this._strings);
  final Map<String, String> _strings;

  @override
  Future<ByteData> load(String key) async {
    final s = _strings[key];
    if (s == null) {
      throw FlutterError('Missing asset: $key');
    }
    return ByteData.view(Uint8List.fromList(utf8.encode(s)).buffer);
  }
}

FoodsRepository makeFoodsRepo({
  List<Map<String, dynamic>> seed = const [],
  DateTime Function()? clock,
}) {
  final bundle = MapBundle({
    'assets/mock_data/foods.json': json.encode(seed),
  });
  return FoodsRepository(bundle: bundle, clock: clock);
}

MealsRepository makeMealsRepo({
  List<Map<String, dynamic>> seed = const [],
  DateTime Function()? clock,
}) {
  final bundle = MapBundle({
    'assets/mock_data/meals.json': json.encode(seed),
  });
  return MealsRepository(bundle: bundle, clock: clock);
}

Widget wrapMealsApp({
  required Widget child,
  required FoodsRepository foodsRepo,
  required MealsRepository mealsRepo,
}) {
  return ProviderScope(
    overrides: [
      foodsRepositoryProvider.overrideWithValue(foodsRepo),
      mealsRepositoryProvider.overrideWithValue(mealsRepo),
    ],
    child: MaterialApp(
      theme: NSTheme.light(),
      home: child,
    ),
  );
}

Map<String, dynamic> seedFoodJson({
  required int id,
  required String name,
  String? brand,
  num calories = 100,
  num totalFatG = 1,
  num totalCarbsG = 10,
  num proteinG = 5,
  num sodiumMg = 50,
  num? fiberG,
  String source = 'manual',
  String updatedAt = '2026-04-26T00:00:00.000Z',
}) =>
    {
      'id': id,
      'user_id': 1,
      'name': name,
      'brand': brand,
      'serving_size_amount': 1,
      'serving_size_unit': 'cup',
      'description': null,
      'servings_per_container': null,
      'calories': calories,
      'total_fat_g': totalFatG,
      'total_carbs_g': totalCarbsG,
      'protein_g': proteinG,
      'sodium_mg': sodiumMg,
      'calories_from_fat': null,
      'saturated_fat_g': null,
      'trans_fat_g': null,
      'polyunsaturated_fat_g': null,
      'monounsaturated_fat_g': null,
      'fiber_g': fiberG,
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
      'source': source,
      'ocr_confidence': null,
      'created_at': '2026-04-26T00:00:00.000Z',
      'updated_at': updatedAt,
    };

Food sampleFood({
  int id = 1,
  String name = 'Sample',
  String? brand,
  num calories = 100,
  num totalFatG = 1,
  num totalCarbsG = 10,
  num proteinG = 5,
  num sodiumMg = 50,
  num? fiberG,
}) =>
    Food.fromJson(
      seedFoodJson(
        id: id,
        name: name,
        brand: brand,
        calories: calories,
        totalFatG: totalFatG,
        totalCarbsG: totalCarbsG,
        proteinG: proteinG,
        sodiumMg: sodiumMg,
        fiberG: fiberG,
      ),
    );

Map<String, dynamic> seedMealJson({
  required int id,
  required String name,
  required List<Map<String, dynamic>> components,
  String? notes,
  String createdAt = '2026-04-26T00:00:00.000Z',
  String updatedAt = '2026-04-26T00:00:00.000Z',
}) =>
    {
      'id': id,
      'user_id': 1,
      'name': name,
      'notes': notes,
      'components': components,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };

Map<String, dynamic> seedComponentJson({
  required int id,
  required int mealId,
  required int foodId,
  num servingMultiplier = 1.0,
  required int position,
}) =>
    {
      'id': id,
      'meal_id': mealId,
      'food_id': foodId,
      'serving_multiplier': servingMultiplier,
      'position': position,
    };
