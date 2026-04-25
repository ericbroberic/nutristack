import 'package:flutter/material.dart';

import 'ns_tokens.dart';

abstract final class NSTypography {
  static TextTheme textTheme(NSTokens t) {
    final fg1 = t.fg1;
    final fg2 = t.fg2;
    final fg3 = t.fg3;

    return TextTheme(
      // display → displayLarge: 40px, Fraunces 500, opsz 144, ls -0.02em
      displayLarge: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 40,
        height: 1.05,
        letterSpacing: -0.80, // -0.02em * 40
        fontVariations: const [
          FontVariation('opsz', 144),
          FontVariation('wght', 500),
        ],
        color: fg1,
      ),
      // h1 → displayMedium: 30px, Fraunces 500, opsz 72, ls -0.015em
      displayMedium: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 30,
        height: 1.15,
        letterSpacing: -0.45, // -0.015em * 30
        fontVariations: const [
          FontVariation('opsz', 72),
          FontVariation('wght', 500),
        ],
        color: fg1,
      ),
      displaySmall: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 24,
        height: 1.2,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      // h2 → headlineMedium: 22px, InterTight 600, ls -0.01em
      headlineMedium: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 22,
        height: 1.25,
        letterSpacing: -0.22, // -0.01em * 22
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 20,
        height: 1.3,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      // h3 → titleLarge: 18px, InterTight 600
      titleLarge: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 18,
        height: 1.30,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      titleMedium: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 16,
        height: 1.4,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      titleSmall: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 14,
        height: 1.4,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg1,
      ),
      // body → bodyLarge: 16px, InterTight 400
      bodyLarge: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 16,
        height: 1.45,
        fontVariations: const [FontVariation('wght', 400)],
        color: fg2,
      ),
      // body-sm → bodyMedium: 14px, InterTight 400
      bodyMedium: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 14,
        height: 1.40,
        fontVariations: const [FontVariation('wght', 400)],
        color: fg2,
      ),
      // caption → bodySmall: 12px, InterTight 400, ls 0.01em
      bodySmall: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 12,
        height: 1.35,
        letterSpacing: 0.12, // 0.01em * 12
        fontVariations: const [FontVariation('wght', 400)],
        color: fg3,
      ),
      // micro → labelSmall: 11px, InterTight 600
      labelSmall: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 11,
        height: 1.30,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg3,
      ),
      labelMedium: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 12,
        height: 1.35,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg2,
      ),
      labelLarge: TextStyle(
        fontFamily: 'InterTight',
        fontSize: 14,
        height: 1.40,
        fontVariations: const [FontVariation('wght', 600)],
        color: fg2,
      ),
    );
  }

  // Eyebrow: micro + uppercase + 0.14em tracking. Uppercase applied by widget.
  static TextStyle eyebrow(NSTokens t) => TextStyle(
        fontFamily: 'InterTight',
        fontSize: 11,
        height: 1.30,
        letterSpacing: 1.54, // 0.14em * 11
        fontVariations: const [FontVariation('wght', 600)],
        color: t.fg3,
      );

  // Metric styles: JetBrains Mono with tabular figures
  static TextStyle metricXl(NSTokens t) => TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 48,
        height: 1.0,
        letterSpacing: -0.96, // -0.02em * 48
        fontVariations: const [FontVariation('wght', 500)],
        fontFeatures: const [FontFeature.tabularFigures()],
        color: t.fg1,
      );

  static TextStyle metricL(NSTokens t) => TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 28,
        height: 1.1,
        fontVariations: const [FontVariation('wght', 500)],
        fontFeatures: const [FontFeature.tabularFigures()],
        color: t.fg1,
      );

  static TextStyle metricM(NSTokens t) => TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 20,
        height: 1.2,
        fontVariations: const [FontVariation('wght', 500)],
        fontFeatures: const [FontFeature.tabularFigures()],
        color: t.fg1,
      );
}
