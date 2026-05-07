import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/foods_repository.dart';
import 'package:nutristack/data/models/food.dart';

class _MapBundle extends CachingAssetBundle {
  _MapBundle(this._strings);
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

Map<String, dynamic> _seedJson({
  required int id,
  required String name,
  required String updatedAt,
  String source = 'manual',
}) =>
    {
      'id': id,
      'user_id': 1,
      'name': name,
      'brand': null,
      'serving_size_amount': 1,
      'serving_size_unit': 'cup',
      'description': null,
      'servings_per_container': null,
      'calories': 100 + id,
      'total_fat_g': 1,
      'total_carbs_g': 10,
      'protein_g': 5,
      'sodium_mg': 50,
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
      'source': source,
      'ocr_confidence': null,
      'created_at': '2026-04-26T00:00:00.000Z',
      'updated_at': updatedAt,
    };

Food _draft({String name = 'New Food'}) => Food(
      id: 0,
      userId: 1,
      name: name,
      servingSizeAmount: 1,
      servingSizeUnit: 'cup',
      calories: 200,
      totalFatG: 1,
      totalCarbsG: 20,
      proteinG: 5,
      sodiumMg: 50,
      source: FoodSource.manual,
      createdAt: DateTime.parse('2026-04-26T00:00:00.000Z'),
      updatedAt: DateTime.parse('2026-04-26T00:00:00.000Z'),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<FoodsRepository> makeRepo({
    List<Map<String, dynamic>> seed = const [],
    DateTime Function()? clock,
  }) async {
    final bundle = _MapBundle({
      'assets/mock_data/foods.json': json.encode(seed),
    });
    return FoodsRepository(bundle: bundle, clock: clock);
  }

  test('list() returns seeded items in updatedAt-desc order', () async {
    final repo = await makeRepo(
      seed: [
        _seedJson(id: 1, name: 'Older', updatedAt: '2026-04-20T00:00:00.000Z'),
        _seedJson(id: 2, name: 'Newer', updatedAt: '2026-04-25T00:00:00.000Z'),
      ],
    );
    final list = await repo.list();
    expect(list.length, 2);
    expect(list.first.name, 'Newer');
    expect(list.last.name, 'Older');
  });

  test('create() assigns id = max + 1 and broadcasts on watch', () async {
    final clockTime = DateTime.parse('2026-05-01T00:00:00.000Z');
    final repo = await makeRepo(
      seed: [
        _seedJson(id: 3, name: 'A', updatedAt: '2026-04-25T00:00:00.000Z'),
      ],
      clock: () => clockTime,
    );

    final received = <int>[];
    final sub = repo.watch().listen((foods) {
      received.add(foods.length);
    });
    // Allow the initial yield from the async generator to land.
    await pumpEventQueue();

    final created = await repo.create(_draft(name: 'Brand New'));
    expect(created.id, 4);
    expect(created.createdAt, clockTime);
    expect(created.updatedAt, clockTime);

    await pumpEventQueue();
    expect(received, containsAllInOrder(<int>[1, 2]));
    await sub.cancel();

    final list = await repo.list();
    expect(list.first.name, 'Brand New');
  });

  test('update() bumps updatedAt and broadcasts', () async {
    var clockTime = DateTime.parse('2026-04-25T00:00:00.000Z');
    final repo = await makeRepo(
      seed: [
        _seedJson(id: 5, name: 'Foo', updatedAt: '2026-04-20T00:00:00.000Z'),
      ],
      clock: () => clockTime,
    );
    final original = (await repo.getById(5))!;
    clockTime = DateTime.parse('2026-04-26T00:00:00.000Z');
    final updated = await repo.update(original.copyWith(name: 'Bar'));
    expect(updated.name, 'Bar');
    expect(updated.updatedAt, clockTime);
  });

  test('delete() removes by id and broadcasts', () async {
    final repo = await makeRepo(
      seed: [
        _seedJson(id: 1, name: 'A', updatedAt: '2026-04-20T00:00:00.000Z'),
        _seedJson(id: 2, name: 'B', updatedAt: '2026-04-21T00:00:00.000Z'),
      ],
    );
    await repo.delete(1);
    final list = await repo.list();
    expect(list.length, 1);
    expect(list.first.id, 2);
  });

  test('getById(missing) returns null', () async {
    final repo = await makeRepo();
    expect(await repo.getById(999), isNull);
  });

  test('create() on empty repo assigns id 1', () async {
    final repo = await makeRepo(
      clock: () => DateTime.parse('2026-04-26T00:00:00.000Z'),
    );
    final created = await repo.create(_draft());
    expect(created.id, 1);
  });
}
