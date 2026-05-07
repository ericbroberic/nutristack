import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models/food.dart';
import '../../theme/ns_tokens.dart';
import '../scanner/scanner_screen.dart';
import 'food_detail_screen.dart';
import 'food_form_screen.dart';
import 'foods_controller.dart';
import 'widgets/add_food_sheet.dart';
import 'widgets/empty_state.dart';
import 'widgets/food_row.dart';
import 'widgets/ns_field.dart';

class FoodsListScreen extends ConsumerStatefulWidget {
  const FoodsListScreen({super.key});

  @override
  ConsumerState<FoodsListScreen> createState() => _FoodsListScreenState();
}

class _FoodsListScreenState extends ConsumerState<FoodsListScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(foodSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final asyncAll = ref.watch(foodsListProvider);
    final asyncFiltered = ref.watch(filteredFoodsProvider);
    final query = ref.watch(foodSearchQueryProvider);

    return Scaffold(
      backgroundColor: ns.bg,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _ListHeaderDelegate(ns: ns),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: NSField(
                      controller: _searchController,
                      placeholder: 'Search by name or brand',
                      icon: PhosphorIconsRegular.magnifyingGlass,
                      onChanged: (v) =>
                          ref.read(foodSearchQueryProvider.notifier).state = v,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Text(
                      'RECENT',
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 11,
                        letterSpacing: 2,
                        fontVariations: const [FontVariation('wght', 600)],
                        color: ns.fg3,
                      ),
                    ),
                  ),
                ),
                _buildBody(asyncAll, asyncFiltered, query),
                const SliverToBoxAdapter(child: SizedBox(height: 140)),
              ],
            ),
            Positioned(
              right: 20,
              bottom: 92,
              child: _Fab(
                onTap: () => _openSheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    AsyncValue<List<Food>> asyncAll,
    AsyncValue<List<Food>> asyncFiltered,
    String query,
  ) {
    return asyncFiltered.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Error: $e'),
        ),
      ),
      data: (filtered) {
        if (filtered.isEmpty) {
          final allEmpty = asyncAll.maybeWhen(
            data: (foods) => foods.isEmpty,
            orElse: () => false,
          );
          final isQuerying = query.trim().isNotEmpty;
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: isQuerying
                  ? FoodsEmptyState(title: 'No foods match "$query".')
                  : (allEmpty
                      ? const FoodsEmptyState(
                          title: 'No foods yet.',
                          subtitle: 'Add one to get started.',
                        )
                      : const SizedBox.shrink()),
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: filtered.length,
            itemBuilder: (ctx, i) {
              final food = filtered[i];
              final isLast = i == filtered.length - 1;
              return FoodRow(
                food: food,
                divider: !isLast,
                onTap: () {
                  Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FoodDetailScreen(foodId: food.id),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openSheet(BuildContext context) {
    return AddFoodSheet.show(
      context,
      scanEnabled: true,
      onScan: () {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => const ScannerScreen(),
          ),
        );
      },
      onManual: () {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const FoodFormScreen.create(),
          ),
        );
      },
    );
  }
}

class _ListHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ListHeaderDelegate({required this.ns});
  final NSTokens ns;

  @override
  double get minExtent => 52;

  @override
  double get maxExtent => 52;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      true;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: ns.bg,
        border: Border(bottom: BorderSide(color: ns.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Icon(
              PhosphorIconsRegular.dotsThree,
              size: 22,
              color: ns.fg2,
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                'Foods',
                style: TextStyle(
                  fontFamily: 'InterTight',
                  fontSize: 16,
                  fontVariations: const [FontVariation('wght', 600)],
                  color: ns.fg1,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Align(
              alignment: Alignment.centerRight,
              child: Icon(
                PhosphorIconsRegular.gearSix,
                size: 20,
                color: ns.fg2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fab extends StatelessWidget {
  const _Fab({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: ns.accent,
            shape: BoxShape.circle,
            boxShadow: ns.fabShadow,
          ),
          child: const Icon(
            PhosphorIconsBold.plus,
            size: 26,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
