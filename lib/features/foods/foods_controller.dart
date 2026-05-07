import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/foods_repository.dart';
import '../../data/models/food.dart';

final foodsListProvider = StreamProvider<List<Food>>((ref) {
  final repo = ref.watch(foodsRepositoryProvider);
  return repo.watch();
});

final foodSearchQueryProvider = StateProvider<String>((_) => '');

final filteredFoodsProvider = Provider<AsyncValue<List<Food>>>((ref) {
  final all = ref.watch(foodsListProvider);
  final q = ref.watch(foodSearchQueryProvider).trim().toLowerCase();
  return all.whenData((foods) {
    if (q.isEmpty) return foods;
    return foods.where((f) {
      final inName = f.name.toLowerCase().contains(q);
      final inBrand = f.brand?.toLowerCase().contains(q) ?? false;
      return inName || inBrand;
    }).toList();
  });
});
