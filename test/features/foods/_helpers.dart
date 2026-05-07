import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutristack/data/foods_repository.dart';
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

FoodsRepository makeRepo({
  List<Map<String, dynamic>> seed = const [],
  DateTime Function()? clock,
}) {
  final bundle = MapBundle({
    'assets/mock_data/foods.json': json.encode(seed),
  });
  return FoodsRepository(bundle: bundle, clock: clock);
}

Widget wrapApp({
  required Widget child,
  required FoodsRepository repo,
}) {
  return ProviderScope(
    overrides: [
      foodsRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      theme: NSTheme.light(),
      home: child,
    ),
  );
}

Map<String, dynamic> seedJson({
  required int id,
  required String name,
  String? brand,
  num calories = 100,
  String source = 'manual',
  num? ocrConfidence,
  num? polyunsaturatedFatG,
  num? vitaminAMcg,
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
      'total_fat_g': 1,
      'total_carbs_g': 10,
      'protein_g': 5,
      'sodium_mg': 50,
      'calories_from_fat': null,
      'saturated_fat_g': null,
      'trans_fat_g': null,
      'polyunsaturated_fat_g': polyunsaturatedFatG,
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
      'vitamin_a_mcg': vitaminAMcg,
      'vitamin_c_mg': null,
      'source': source,
      'ocr_confidence': ocrConfidence,
      'created_at': '2026-04-26T00:00:00.000Z',
      'updated_at': updatedAt,
    };

Food sampleFood({
  int id = 1,
  String name = 'Sample',
  String? brand,
  num calories = 100,
  FoodSource source = FoodSource.manual,
  num? ocrConfidence,
  num? polyunsaturatedFatG,
  num? vitaminAMcg,
}) =>
    Food.fromJson(
      seedJson(
        id: id,
        name: name,
        brand: brand,
        calories: calories,
        source: source.json,
        ocrConfidence: ocrConfidence,
        polyunsaturatedFatG: polyunsaturatedFatG,
        vitaminAMcg: vitaminAMcg,
      ),
    );
