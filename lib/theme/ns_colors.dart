import 'package:flutter/painting.dart';

class NSPalette {
  const NSPalette({
    required this.paper50,
    required this.paper100,
    required this.paper200,
    required this.paper300,
    required this.ink900,
    required this.ink700,
    required this.ink500,
    required this.ink300,
    required this.moss900,
    required this.moss700,
    required this.moss500,
    required this.moss300,
    required this.moss100,
    required this.moss50,
    required this.ember700,
    required this.ember500,
    required this.ember300,
    required this.ember100,
    required this.macroProtein,
    required this.macroCarbs,
    required this.macroFats,
    required this.macroFiber,
    required this.surface,
    required this.surfaceMuted,
    required this.fgOnBrand,
    required this.fgOnEmber,
    required this.ok,
    required this.warn,
    required this.err,
    required this.info,
    required this.chipProteinBg,
    required this.chipProteinFg,
    required this.chipCarbsBg,
    required this.chipCarbsFg,
    required this.chipFatsBg,
    required this.chipFatsFg,
    required this.chipFiberBg,
    required this.chipFiberFg,
  });

  final Color paper50;
  final Color paper100;
  final Color paper200;
  final Color paper300;

  final Color ink900;
  final Color ink700;
  final Color ink500;
  final Color ink300;

  final Color moss900;
  final Color moss700;
  final Color moss500;
  final Color moss300;
  final Color moss100;
  final Color moss50;

  final Color ember700;
  final Color ember500;
  final Color ember300;
  final Color ember100;

  final Color macroProtein;
  final Color macroCarbs;
  final Color macroFats;
  final Color macroFiber;

  final Color surface;
  final Color surfaceMuted;
  final Color fgOnBrand;
  final Color fgOnEmber;

  final Color ok;
  final Color warn;
  final Color err;
  final Color info;

  final Color chipProteinBg;
  final Color chipProteinFg;
  final Color chipCarbsBg;
  final Color chipCarbsFg;
  final Color chipFatsBg;
  final Color chipFatsFg;
  final Color chipFiberBg;
  final Color chipFiberFg;
}

abstract final class NSColors {
  static const light = NSPalette(
    paper50: Color(0xFFFBF8F3),
    paper100: Color(0xFFF5F0E6),
    paper200: Color(0xFFEBE4D4),
    paper300: Color(0xFFD9CFB8),
    ink900: Color(0xFF1C2A22),
    ink700: Color(0xFF3B4A40),
    ink500: Color(0xFF6B7A70),
    ink300: Color(0xFFA6B0A8),
    moss900: Color(0xFF1F3A2B),
    moss700: Color(0xFF2F5B41),
    moss500: Color(0xFF4E8561),
    moss300: Color(0xFF9BBBA4),
    moss100: Color(0xFFD9E6DC),
    moss50: Color(0xFFECF2EE),
    ember700: Color(0xFFB85A1C),
    ember500: Color(0xFFE07A2D),
    ember300: Color(0xFFF2B279),
    ember100: Color(0xFFFBE4CC),
    macroProtein: Color(0xFFC0573B),
    macroCarbs: Color(0xFFD9A441),
    macroFats: Color(0xFF6C8A6A),
    macroFiber: Color(0xFF8A6FAE),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF5F0E6),
    fgOnBrand: Color(0xFFF8F4EC),
    fgOnEmber: Color(0xFFFFFFFF),
    ok: Color(0xFF4E8561),
    warn: Color(0xFFD9A441),
    err: Color(0xFFB14B3B),
    info: Color(0xFF4A7AA8),
    chipProteinBg: Color(0xFFF4DCD4),
    chipProteinFg: Color(0xFF7A2F1E),
    chipCarbsBg: Color(0xFFF7E8C4),
    chipCarbsFg: Color(0xFF7A5A15),
    chipFatsBg: Color(0xFFDDE5DC),
    chipFatsFg: Color(0xFF324930),
    chipFiberBg: Color(0xFFE3DBEE),
    chipFiberFg: Color(0xFF44336B),
  );

  static const dark = NSPalette(
    paper50: Color(0xFF141916),
    paper100: Color(0xFF1C2320),
    paper200: Color(0xFF242C28),
    paper300: Color(0xFF323B36),
    ink900: Color(0xFFF2EEE3),
    ink700: Color(0xFFC4C8BF),
    ink500: Color(0xFF8A8F87),
    ink300: Color(0xFF5A5F58),
    moss900: Color(0xFFD9E6DC),
    moss700: Color(0xFF8BB79A),
    moss500: Color(0xFF6DA083),
    moss300: Color(0xFF3E6B52),
    moss100: Color(0xFF243129),
    moss50: Color(0xFF1A2320),
    ember700: Color(0xFFF2B279),
    ember500: Color(0xFFE89358),
    ember300: Color(0xFFB56E30),
    ember100: Color(0xFF33231A),
    macroProtein: Color(0xFFE37C5E),
    macroCarbs: Color(0xFFE8BA5B),
    macroFats: Color(0xFF8CA98A),
    macroFiber: Color(0xFFAD94CF),
    surface: Color(0xFF1F2622),
    surfaceMuted: Color(0xFF1C2320),
    fgOnBrand: Color(0xFF0F1411),
    fgOnEmber: Color(0xFFFFFFFF),
    ok: Color(0xFF6DA083),
    warn: Color(0xFFE8BA5B),
    err: Color(0xFFE08374),
    info: Color(0xFF6A9AC8),
    chipProteinBg: Color(0xFF3A1F18),
    chipProteinFg: Color(0xFFF2A88E),
    chipCarbsBg: Color(0xFF3A2E14),
    chipCarbsFg: Color(0xFFF2D27C),
    chipFatsBg: Color(0xFF1F2A1E),
    chipFatsFg: Color(0xFFB8CFB6),
    chipFiberBg: Color(0xFF2A2236),
    chipFiberFg: Color(0xFFCDB8E8),
  );
}
