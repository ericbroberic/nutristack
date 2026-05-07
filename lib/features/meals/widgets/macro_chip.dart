import 'package:flutter/material.dart';

import '../../../theme/ns_tokens.dart';

enum MacroTone { protein, carbs, fats, fiber, plan, scan }

class MacroChip extends StatelessWidget {
  const MacroChip({super.key, required this.tone, required this.label});

  final MacroTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final colors = _toneColors(ns, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'InterTight',
          fontSize: 11.5,
          letterSpacing: 0.02,
          fontVariations: const [FontVariation('wght', 600)],
          color: colors.fg,
          height: 1.2,
        ),
      ),
    );
  }

  static _ChipColors _toneColors(NSTokens ns, MacroTone t) {
    switch (t) {
      case MacroTone.protein:
        return _ChipColors(ns.chipProteinBg, ns.chipProteinFg);
      case MacroTone.carbs:
        return _ChipColors(ns.chipCarbsBg, ns.chipCarbsFg);
      case MacroTone.fats:
        return _ChipColors(ns.chipFatsBg, ns.chipFatsFg);
      case MacroTone.fiber:
        return _ChipColors(ns.chipFiberBg, ns.chipFiberFg);
      case MacroTone.plan:
        return _ChipColors(ns.brandSoft, ns.brandHover);
      case MacroTone.scan:
        return _ChipColors(ns.accentSoft, ns.accentHover);
    }
  }
}

class _ChipColors {
  const _ChipColors(this.bg, this.fg);
  final Color bg;
  final Color fg;
}
