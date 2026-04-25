import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/theme/ns_theme.dart';
import 'package:nutristack/theme/ns_tokens.dart';

void main() {
  group('NSTokens', () {
    test('light palette resolves brand to moss-700', () {
      expect(NSTokens.light().brand, const Color(0xFF2F5B41));
    });

    test('dark palette resolves brand to lifted moss', () {
      expect(NSTokens.dark().brand, const Color(0xFF8BB79A));
    });

    test('chip protein pair uses hand-tuned values', () {
      final t = NSTokens.light();
      expect(t.chipProteinBg, const Color(0xFFF4DCD4));
      expect(t.chipProteinFg, const Color(0xFF7A2F1E));
    });
  });

  testWidgets('Theme.extensions<NSTokens> resolves on a built tree', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) {
            expect(ctx.ns.brand, const Color(0xFF2F5B41));
            return const SizedBox();
          },
        ),
      ),
    );
  });
}
