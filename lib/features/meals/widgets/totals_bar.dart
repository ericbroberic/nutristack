import 'package:flutter/material.dart';

import '../../../theme/ns_tokens.dart';
import '../services/meal_totals.dart';
import 'macro_chip.dart';

class TotalsBar extends StatelessWidget {
  const TotalsBar({super.key, required this.totals});

  final MealTotals totals;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        decoration: BoxDecoration(
          color: ns.surface,
          border: Border(top: BorderSide(color: ns.fg1, width: 2)),
          boxShadow: ns.shadows3,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL',
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 11,
                    letterSpacing: 2,
                    fontVariations: const [FontVariation('wght', 600)],
                    color: ns.fg3,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${totals.kcalRounded}',
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 28,
                        fontVariations: const [FontVariation('wght', 500)],
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: ns.fg1,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'KCAL',
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 12,
                        letterSpacing: 1,
                        fontVariations: const [FontVariation('wght', 400)],
                        color: ns.fg3,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                MacroChip(
                  tone: MacroTone.protein,
                  label: 'Protein ${totals.proteinG.round()} g',
                ),
                MacroChip(
                  tone: MacroTone.carbs,
                  label: 'Carbs ${totals.totalCarbsG.round()} g',
                ),
                MacroChip(
                  tone: MacroTone.fats,
                  label: 'Fats ${totals.totalFatG.round()} g',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
