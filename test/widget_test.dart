import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/app.dart';
import 'package:nutristack/theme/ns_theme.dart';
import 'package:nutristack/theme/ns_tokens.dart';

void main() {
  testWidgets('bootstrap home renders with NS theme bg', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) {
            final tokens = ctx.ns;
            return Scaffold(
              backgroundColor: tokens.bg,
              body: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets('NutriStackApp builds without error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NutriStackApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
