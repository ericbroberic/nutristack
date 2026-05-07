import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../data/models/food.dart';
import '../../../theme/ns_colors.dart';
import '../../../theme/ns_tokens.dart';
import '../food_serving.dart';

class FoodRow extends StatelessWidget {
  const FoodRow({
    super.key,
    required this.food,
    this.onTap,
    this.divider = true,
  });

  final Food food;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final scannedColor =
        ns.isDark ? NSColors.dark.ember700 : NSColors.light.ember700;

    final subtitleSegments = <InlineSpan>[];
    if (food.brand != null && food.brand!.isNotEmpty) {
      subtitleSegments.add(TextSpan(text: '${food.brand} · '));
    }
    subtitleSegments.add(TextSpan(text: foodServingDisplay(food)));
    if (food.source == FoodSource.scanLabel) {
      subtitleSegments.add(const TextSpan(text: ' · '));
      subtitleSegments.add(
        TextSpan(
          text: 'scanned',
          style: TextStyle(
            color: scannedColor,
            fontVariations: const [FontVariation('wght', 600)],
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: ns.border))
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 15,
                        fontVariations: const [FontVariation('wght', 600)],
                        color: ns.fg1,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(children: subtitleSegments),
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 12.5,
                        fontVariations: const [FontVariation('wght', 400)],
                        color: ns.fg3,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatKcal(food.calories),
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 16,
                        fontVariations: const [FontVariation('wght', 500)],
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: ns.fg1,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'KCAL',
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 10,
                        letterSpacing: 1,
                        fontVariations: const [FontVariation('wght', 400)],
                        color: ns.fg3,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 16,
                color: ns.fg4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatKcal(num n) {
    if (n == n.toInt()) return n.toInt().toString();
    return n.toString();
  }
}
