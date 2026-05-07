import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/food.dart';

class FoodsRepository {
  FoodsRepository({AssetBundle? bundle, DateTime Function()? clock})
      : _bundle = bundle ?? rootBundle,
        _clock = clock ?? DateTime.now;

  final AssetBundle _bundle;
  final DateTime Function() _clock;
  final StreamController<List<Food>> _controller =
      StreamController<List<Food>>.broadcast();

  List<Food>? _cache;
  Future<void>? _loading;

  Future<List<Food>> list() async {
    await _ensureLoaded();
    return _sorted(_cache!);
  }

  Future<Food?> getById(int id) async {
    await _ensureLoaded();
    for (final f in _cache!) {
      if (f.id == id) return f;
    }
    return null;
  }

  Future<Food> create(Food draft) async {
    await _ensureLoaded();
    final now = _clock();
    final nextId = _cache!.isEmpty
        ? 1
        : _cache!.map((f) => f.id).reduce((a, b) => a > b ? a : b) + 1;
    final created = draft.copyWith(
      id: nextId,
      createdAt: now,
      updatedAt: now,
    );
    _cache!.add(created);
    _broadcast();
    return created;
  }

  Future<Food> update(Food food) async {
    await _ensureLoaded();
    final idx = _cache!.indexWhere((f) => f.id == food.id);
    if (idx == -1) {
      throw StateError('Food id=${food.id} not found');
    }
    final now = _clock();
    final next = food.copyWith(updatedAt: now);
    _cache![idx] = next;
    _broadcast();
    return next;
  }

  Future<void> delete(int id) async {
    await _ensureLoaded();
    _cache!.removeWhere((f) => f.id == id);
    _broadcast();
  }

  Stream<List<Food>> watch() async* {
    await _ensureLoaded();
    yield _sorted(_cache!);
    yield* _controller.stream;
  }

  Future<void> _ensureLoaded() {
    if (_cache != null) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    final raw = await _bundle.loadString('assets/mock_data/foods.json');
    final list = json.decode(raw) as List<dynamic>;
    _cache = list
        .map((e) => Food.fromJson(e as Map<String, dynamic>))
        .toList(growable: true);
  }

  void _broadcast() {
    _controller.add(_sorted(_cache!));
  }

  List<Food> _sorted(List<Food> input) {
    final copy = List<Food>.from(input);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }
}

final foodsRepositoryProvider =
    Provider<FoodsRepository>((_) => FoodsRepository());
