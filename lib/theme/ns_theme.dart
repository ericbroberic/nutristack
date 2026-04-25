import 'package:flutter/material.dart';

import 'ns_tokens.dart';
import 'ns_typography.dart';

abstract final class NSTheme {
  static ThemeData light() => _build(NSTokens.light());
  static ThemeData dark() => _build(NSTokens.dark());

  static ThemeData _build(NSTokens t) {
    final brightness = t.isDark ? Brightness.dark : Brightness.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: t.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: t.brand,
        brightness: brightness,
      ).copyWith(
        primary: t.brand,
        secondary: t.accent,
        surface: t.surface,
        error: t.err,
      ),
      textTheme: NSTypography.textTheme(t),
      extensions: [t],
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}
