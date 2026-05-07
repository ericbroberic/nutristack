import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/meal.dart';

/// Pre-persistence shape for components — the repo assigns ids + meal_id +
/// position on create/update.
class MealComponentDraft {
  const MealComponentDraft({
    required this.foodId,
    required this.servingMultiplier,
  });

  final int foodId;
  final num servingMultiplier;
}

class MealsRepository {
  MealsRepository({AssetBundle? bundle, DateTime Function()? clock})
      : _bundle = bundle ?? rootBundle,
        _clock = clock ?? DateTime.now;

  final AssetBundle _bundle;
  final DateTime Function() _clock;
  final StreamController<List<Meal>> _controller =
      StreamController<List<Meal>>.broadcast();

  List<Meal>? _cache;
  Future<void>? _loading;

  static const _userIdFallback = 1;

  Future<List<Meal>> list() async {
    await _ensureLoaded();
    return _sorted(_cache!);
  }

  Future<Meal?> getById(int id) async {
    await _ensureLoaded();
    for (final m in _cache!) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<Meal> create({
    required String name,
    String? notes,
    required List<MealComponentDraft> components,
  }) async {
    await _ensureLoaded();
    final now = _clock();
    final nextMealId = _cache!.isEmpty
        ? 1
        : _cache!.map((m) => m.id).reduce((a, b) => a > b ? a : b) + 1;
    final ordered = _materializeComponents(
      mealId: nextMealId,
      drafts: components,
      previous: const [],
    );
    final meal = Meal(
      id: nextMealId,
      userId: _userIdFallback,
      name: name,
      notes: notes,
      components: ordered,
      createdAt: now,
      updatedAt: now,
    );
    _cache!.add(meal);
    _broadcast();
    return meal;
  }

  Future<Meal> update(
    Meal meal, {
    required List<MealComponentDraft> components,
  }) async {
    await _ensureLoaded();
    final idx = _cache!.indexWhere((m) => m.id == meal.id);
    if (idx == -1) {
      throw StateError('Meal id=${meal.id} not found');
    }
    final now = _clock();
    final ordered = _materializeComponents(
      mealId: meal.id,
      drafts: components,
      previous: _cache![idx].components,
    );
    final next = meal.copyWith(
      components: ordered,
      updatedAt: now,
    );
    _cache![idx] = next;
    _broadcast();
    return next;
  }

  Future<void> delete(int id) async {
    await _ensureLoaded();
    _cache!.removeWhere((m) => m.id == id);
    _broadcast();
  }

  Stream<List<Meal>> watch() async* {
    await _ensureLoaded();
    yield _sorted(_cache!);
    yield* _controller.stream;
  }

  /// Best-effort id stability: when a draft's foodId matches an existing
  /// component, keep that component's id. New entries get fresh ids assigned
  /// after exhausting the existing pool.
  List<MealComponent> _materializeComponents({
    required int mealId,
    required List<MealComponentDraft> drafts,
    required List<MealComponent> previous,
  }) {
    final available = List<MealComponent>.from(previous);
    int nextId = 1;
    for (final c in previous) {
      if (c.id >= nextId) nextId = c.id + 1;
    }
    final out = <MealComponent>[];
    for (var i = 0; i < drafts.length; i++) {
      final d = drafts[i];
      final matchIdx =
          available.indexWhere((c) => c.foodId == d.foodId);
      int id;
      if (matchIdx != -1) {
        id = available[matchIdx].id;
        available.removeAt(matchIdx);
      } else {
        id = nextId++;
      }
      out.add(
        MealComponent(
          id: id,
          mealId: mealId,
          foodId: d.foodId,
          servingMultiplier: d.servingMultiplier,
          position: i,
        ),
      );
    }
    return out;
  }

  Future<void> _ensureLoaded() {
    if (_cache != null) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    final raw = await _bundle.loadString('assets/mock_data/meals.json');
    final list = json.decode(raw) as List<dynamic>;
    _cache = list
        .map((e) => Meal.fromJson(e as Map<String, dynamic>))
        .toList(growable: true);
  }

  void _broadcast() {
    _controller.add(_sorted(_cache!));
  }

  List<Meal> _sorted(List<Meal> input) {
    final copy = List<Meal>.from(input);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }
}

final mealsRepositoryProvider =
    Provider<MealsRepository>((_) => MealsRepository());
