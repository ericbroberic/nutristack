import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models/food.dart';
import '../../theme/ns_tokens.dart';
import '../foods/foods_controller.dart';
import '../foods/widgets/empty_state.dart';
import '../foods/widgets/food_row.dart';
import '../foods/widgets/ns_field.dart';

/// Result of the food picker. `foodId` is set when the user picked a food;
/// `scanRequested` is set when the user tapped "Scan a label" from the
/// empty state. Both null/false means cancel.
class FoodPickerResult {
  const FoodPickerResult.food(this.foodId) : scanRequested = false;
  const FoodPickerResult.scan()
      : foodId = null,
        scanRequested = true;

  final int? foodId;
  final bool scanRequested;
}

class FoodPickerScreen extends ConsumerStatefulWidget {
  const FoodPickerScreen({super.key});

  @override
  ConsumerState<FoodPickerScreen> createState() => _FoodPickerScreenState();
}

class _FoodPickerScreenState extends ConsumerState<FoodPickerScreen> {
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final asyncFoods = ref.watch(foodsListProvider);

    return Scaffold(
      backgroundColor: ns.bg,
      appBar: AppBar(
        backgroundColor: ns.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.x, size: 22, color: ns.fg1),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Pick a food',
          style: TextStyle(
            fontFamily: 'InterTight',
            fontSize: 16,
            fontVariations: const [FontVariation('wght', 600)],
            color: ns.fg1,
          ),
        ),
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: ns.border)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: NSField(
                controller: _searchController,
                placeholder: 'Search by name or brand',
                icon: PhosphorIconsRegular.magnifyingGlass,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: asyncFoods.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Error: $e'),
                ),
                data: (foods) {
                  final q = _query.trim().toLowerCase();
                  final filtered = q.isEmpty
                      ? foods
                      : foods.where((f) {
                          final inName = f.name.toLowerCase().contains(q);
                          final inBrand =
                              f.brand?.toLowerCase().contains(q) ?? false;
                          return inName || inBrand;
                        }).toList(growable: false);
                  if (filtered.isEmpty) {
                    return _emptyState(context, foods, q);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final f = filtered[i];
                      final isLast = i == filtered.length - 1;
                      return FoodRow(
                        food: f,
                        divider: !isLast,
                        onTap: () => Navigator.of(context).pop(
                          FoodPickerResult.food(f.id),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, List<Food> all, String q) {
    final ns = context.ns;
    final isQuerying = q.isNotEmpty;
    if (isQuerying) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: FoodsEmptyState(title: 'No foods match "$q".'),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoodsEmptyState(
            title: 'No foods yet.',
            subtitle: 'Add one from the Foods tab.',
          ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(
              const FoodPickerResult.scan(),
            ),
            icon: Icon(
              PhosphorIconsRegular.camera,
              size: 16,
              color: ns.fg1,
            ),
            label: Text(
              'Scan a label',
              style: TextStyle(
                fontFamily: 'InterTight',
                fontSize: 13,
                fontVariations: const [FontVariation('wght', 600)],
                color: ns.fg1,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: ns.surface,
              side: BorderSide(color: ns.borderStrong),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
