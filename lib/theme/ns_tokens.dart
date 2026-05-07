import 'package:flutter/material.dart';

import 'ns_colors.dart';
import 'ns_shadows.dart';

class NSTokens extends ThemeExtension<NSTokens> {
  const NSTokens({
    required this.bg,
    required this.bgElevated,
    required this.bgSunken,
    required this.bgInverse,
    required this.surface,
    required this.surfaceMuted,
    required this.fg1,
    required this.fg2,
    required this.fg3,
    required this.fg4,
    required this.fgOnBrand,
    required this.fgOnEmber,
    required this.border,
    required this.borderStrong,
    required this.borderBrand,
    required this.hairline,
    required this.brand,
    required this.brandHover,
    required this.brandSoft,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.focusRing,
    required this.ok,
    required this.warn,
    required this.err,
    required this.info,
    required this.macroProtein,
    required this.macroCarbs,
    required this.macroFats,
    required this.macroFiber,
    required this.chipProteinBg,
    required this.chipProteinFg,
    required this.chipCarbsBg,
    required this.chipCarbsFg,
    required this.chipFatsBg,
    required this.chipFatsFg,
    required this.chipFiberBg,
    required this.chipFiberFg,
    required this.shadows,
    required this.shadows3,
    required this.fabShadow,
    required this.isDark,
  });

  factory NSTokens.light() {
    const p = NSColors.light;
    return NSTokens(
      bg: p.paper50,
      bgElevated: p.paper100,
      bgSunken: const Color(0xFFF2EDE2),
      bgInverse: p.ink900,
      surface: p.surface,
      surfaceMuted: p.surfaceMuted,
      fg1: p.ink900,
      fg2: p.ink700,
      fg3: p.ink500,
      fg4: p.ink300,
      fgOnBrand: p.fgOnBrand,
      fgOnEmber: p.fgOnEmber,
      border: p.paper200,
      borderStrong: p.paper300,
      borderBrand: p.moss700,
      hairline: const Color(0x0F1C2A22),
      brand: p.moss700,
      brandHover: p.moss900,
      brandSoft: p.moss100,
      accent: p.ember500,
      accentHover: p.ember700,
      accentSoft: p.ember100,
      focusRing: p.moss500,
      ok: p.ok,
      warn: p.warn,
      err: p.err,
      info: p.info,
      macroProtein: p.macroProtein,
      macroCarbs: p.macroCarbs,
      macroFats: p.macroFats,
      macroFiber: p.macroFiber,
      chipProteinBg: p.chipProteinBg,
      chipProteinFg: p.chipProteinFg,
      chipCarbsBg: p.chipCarbsBg,
      chipCarbsFg: p.chipCarbsFg,
      chipFatsBg: p.chipFatsBg,
      chipFatsFg: p.chipFatsFg,
      chipFiberBg: p.chipFiberBg,
      chipFiberFg: p.chipFiberFg,
      shadows: NSShadows.level2Light,
      shadows3: NSShadows.level3Light,
      fabShadow: NSShadows.fabLight,
      isDark: false,
    );
  }

  factory NSTokens.dark() {
    const p = NSColors.dark;
    return NSTokens(
      bg: p.paper50,
      bgElevated: p.paper100,
      bgSunken: const Color(0xFF171D1A),
      bgInverse: p.ink900,
      surface: p.surface,
      surfaceMuted: p.surfaceMuted,
      fg1: p.ink900,
      fg2: p.ink700,
      fg3: p.ink500,
      fg4: p.ink300,
      fgOnBrand: p.fgOnBrand,
      fgOnEmber: p.fgOnEmber,
      border: p.paper200,
      borderStrong: p.paper300,
      borderBrand: p.moss700,
      hairline: const Color(0x0DFFFFFF),
      brand: p.moss700,
      brandHover: p.moss500,
      brandSoft: p.moss100,
      accent: p.ember500,
      accentHover: p.ember700,
      accentSoft: p.ember100,
      focusRing: p.moss500,
      ok: p.ok,
      warn: p.warn,
      err: p.err,
      info: p.info,
      macroProtein: p.macroProtein,
      macroCarbs: p.macroCarbs,
      macroFats: p.macroFats,
      macroFiber: p.macroFiber,
      chipProteinBg: p.chipProteinBg,
      chipProteinFg: p.chipProteinFg,
      chipCarbsBg: p.chipCarbsBg,
      chipCarbsFg: p.chipCarbsFg,
      chipFatsBg: p.chipFatsBg,
      chipFatsFg: p.chipFatsFg,
      chipFiberBg: p.chipFiberBg,
      chipFiberFg: p.chipFiberFg,
      shadows: NSShadows.level2Dark,
      shadows3: NSShadows.level3Dark,
      fabShadow: NSShadows.fabDark,
      isDark: true,
    );
  }

  final Color bg;
  final Color bgElevated;
  final Color bgSunken;
  final Color bgInverse;

  final Color surface;
  final Color surfaceMuted;

  final Color fg1;
  final Color fg2;
  final Color fg3;
  final Color fg4;
  final Color fgOnBrand;
  final Color fgOnEmber;

  final Color border;
  final Color borderStrong;
  final Color borderBrand;
  final Color hairline;

  final Color brand;
  final Color brandHover;
  final Color brandSoft;

  final Color accent;
  final Color accentHover;
  final Color accentSoft;

  final Color focusRing;

  final Color ok;
  final Color warn;
  final Color err;
  final Color info;

  final Color macroProtein;
  final Color macroCarbs;
  final Color macroFats;
  final Color macroFiber;

  final Color chipProteinBg;
  final Color chipProteinFg;
  final Color chipCarbsBg;
  final Color chipCarbsFg;
  final Color chipFatsBg;
  final Color chipFatsFg;
  final Color chipFiberBg;
  final Color chipFiberFg;

  final List<BoxShadow> shadows;
  final List<BoxShadow> shadows3;
  final List<BoxShadow> fabShadow;

  final bool isDark;

  @override
  NSTokens copyWith({
    Color? bg,
    Color? bgElevated,
    Color? bgSunken,
    Color? bgInverse,
    Color? surface,
    Color? surfaceMuted,
    Color? fg1,
    Color? fg2,
    Color? fg3,
    Color? fg4,
    Color? fgOnBrand,
    Color? fgOnEmber,
    Color? border,
    Color? borderStrong,
    Color? borderBrand,
    Color? hairline,
    Color? brand,
    Color? brandHover,
    Color? brandSoft,
    Color? accent,
    Color? accentHover,
    Color? accentSoft,
    Color? focusRing,
    Color? ok,
    Color? warn,
    Color? err,
    Color? info,
    Color? macroProtein,
    Color? macroCarbs,
    Color? macroFats,
    Color? macroFiber,
    Color? chipProteinBg,
    Color? chipProteinFg,
    Color? chipCarbsBg,
    Color? chipCarbsFg,
    Color? chipFatsBg,
    Color? chipFatsFg,
    Color? chipFiberBg,
    Color? chipFiberFg,
    List<BoxShadow>? shadows,
    List<BoxShadow>? shadows3,
    List<BoxShadow>? fabShadow,
    bool? isDark,
  }) {
    return NSTokens(
      bg: bg ?? this.bg,
      bgElevated: bgElevated ?? this.bgElevated,
      bgSunken: bgSunken ?? this.bgSunken,
      bgInverse: bgInverse ?? this.bgInverse,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      fg1: fg1 ?? this.fg1,
      fg2: fg2 ?? this.fg2,
      fg3: fg3 ?? this.fg3,
      fg4: fg4 ?? this.fg4,
      fgOnBrand: fgOnBrand ?? this.fgOnBrand,
      fgOnEmber: fgOnEmber ?? this.fgOnEmber,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      borderBrand: borderBrand ?? this.borderBrand,
      hairline: hairline ?? this.hairline,
      brand: brand ?? this.brand,
      brandHover: brandHover ?? this.brandHover,
      brandSoft: brandSoft ?? this.brandSoft,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentSoft: accentSoft ?? this.accentSoft,
      focusRing: focusRing ?? this.focusRing,
      ok: ok ?? this.ok,
      warn: warn ?? this.warn,
      err: err ?? this.err,
      info: info ?? this.info,
      macroProtein: macroProtein ?? this.macroProtein,
      macroCarbs: macroCarbs ?? this.macroCarbs,
      macroFats: macroFats ?? this.macroFats,
      macroFiber: macroFiber ?? this.macroFiber,
      chipProteinBg: chipProteinBg ?? this.chipProteinBg,
      chipProteinFg: chipProteinFg ?? this.chipProteinFg,
      chipCarbsBg: chipCarbsBg ?? this.chipCarbsBg,
      chipCarbsFg: chipCarbsFg ?? this.chipCarbsFg,
      chipFatsBg: chipFatsBg ?? this.chipFatsBg,
      chipFatsFg: chipFatsFg ?? this.chipFatsFg,
      chipFiberBg: chipFiberBg ?? this.chipFiberBg,
      chipFiberFg: chipFiberFg ?? this.chipFiberFg,
      shadows: shadows ?? this.shadows,
      shadows3: shadows3 ?? this.shadows3,
      fabShadow: fabShadow ?? this.fabShadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  NSTokens lerp(NSTokens? other, double t) => this;
}

extension NSTokensX on BuildContext {
  NSTokens get ns => Theme.of(this).extension<NSTokens>()!;
}
