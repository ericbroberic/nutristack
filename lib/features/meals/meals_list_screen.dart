import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/ns_tokens.dart';
import 'meal_builder_screen.dart';
import 'meals_controller.dart';
import 'services/meal_totals.dart';
import 'widgets/macro_chip.dart';
import 'widgets/meals_empty_state.dart';

class MealsListScreen extends ConsumerWidget {
  const MealsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ns = context.ns;
    final asyncMealsWithFoods = ref.watch(mealsWithFoodsProvider);

    return Scaffold(
      backgroundColor: ns.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _MealsHeaderDelegate(
                ns: ns,
                onNew: () => _openBuilder(context),
              ),
            ),
            _buildBody(context, asyncMealsWithFoods),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncValue<List<MealWithFoods>> asyncMeals,
  ) {
    return asyncMeals.when(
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
      data: (meals) {
        if (meals.isEmpty) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: MealsEmptyState(
                title: 'No meals yet.',
                subtitle: 'Create one to get started.',
              ),
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          sliver: SliverList.builder(
            itemCount: meals.length,
            itemBuilder: (ctx, i) {
              final mwf = meals[i];
              return Padding(
                padding: EdgeInsets.only(bottom: i == meals.length - 1 ? 0 : 12),
                child: MealCard(
                  data: mwf,
                  onTap: () => _openBuilder(context, mealId: mwf.meal.id),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _openBuilder(BuildContext context, {int? mealId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => mealId == null
            ? const MealBuilderScreen.create()
            : MealBuilderScreen.edit(mealId: mealId),
      ),
    );
  }
}

class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.data, required this.onTap});

  final MealWithFoods data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final totals = MealTotals.compute(data.components);
    final count = data.meal.components.length;
    return Material(
      color: ns.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ns.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ns.hairline),
            boxShadow: ns.shadows,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.meal.name,
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 15,
                        fontVariations: const [FontVariation('wght', 600)],
                        color: ns.fg1,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$count ${count == 1 ? 'food' : 'foods'}',
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 13,
                        fontVariations: const [FontVariation('wght', 400)],
                        color: ns.fg3,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MacroChip(
                          tone: MacroTone.protein,
                          label: 'P ${totals.proteinG.round()}g',
                        ),
                        MacroChip(
                          tone: MacroTone.carbs,
                          label: 'C ${totals.totalCarbsG.round()}g',
                        ),
                        MacroChip(
                          tone: MacroTone.fats,
                          label: 'F ${totals.totalFatG.round()}g',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${totals.kcalRounded}',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 22,
                      fontVariations: const [FontVariation('wght', 500)],
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: ns.fg1,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'KCAL',
                    style: TextStyle(
                      fontFamily: 'InterTight',
                      fontSize: 10,
                      letterSpacing: 1,
                      fontVariations: const [FontVariation('wght', 400)],
                      color: ns.fg3,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MealsHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MealsHeaderDelegate({required this.ns, required this.onNew});
  final NSTokens ns;
  final VoidCallback onNew;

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
                'Meals',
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
              child: IconButton(
                icon: Icon(
                  PhosphorIconsRegular.plus,
                  size: 22,
                  color: ns.brand,
                ),
                onPressed: onNew,
                tooltip: 'New meal',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
