import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/foods/widgets/add_food_sheet.dart';

import '../_helpers.dart';

Widget _hostedSheet({
  required bool scanEnabled,
  VoidCallback? onScan,
  VoidCallback? onManual,
}) {
  return wrapApp(
    repo: makeRepo(),
    child: Builder(
      builder: (ctx) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => AddFoodSheet.show(
              ctx,
              scanEnabled: scanEnabled,
              onScan: onScan,
              onManual: onManual ?? () => Navigator.of(ctx).pop(),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('scanEnabled false → "Scan a label" row at 40% opacity, no tap',
      (tester) async {
    var scanCalled = false;
    await tester.pumpWidget(
      _hostedSheet(scanEnabled: false, onScan: () => scanCalled = true),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Scan a label'), findsOneWidget);
    final ignoring = find.ancestor(
      of: find.text('Scan a label'),
      matching:
          find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring),
    );
    expect(ignoring, findsOneWidget);
    final opacity = find.ancestor(
      of: find.text('Scan a label'),
      matching: find.byType(Opacity),
    );
    final widget = tester.widget<Opacity>(opacity);
    expect(widget.opacity, 0.4);

    await tester.tap(find.text('Scan a label'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(scanCalled, isFalse);
  });

  testWidgets('scanEnabled true → row is fully opaque and onScan fires',
      (tester) async {
    var scanCalled = false;
    await tester.pumpWidget(
      _hostedSheet(scanEnabled: true, onScan: () => scanCalled = true),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final ignoring = find.ancestor(
      of: find.text('Scan a label'),
      matching:
          find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring),
    );
    expect(ignoring, findsNothing);

    await tester.tap(find.text('Scan a label'));
    await tester.pumpAndSettle();
    expect(scanCalled, isTrue);
  });

  testWidgets('"Enter manually" row is always enabled regardless of scan flag',
      (tester) async {
    var manualCalled = false;
    await tester.pumpWidget(
      _hostedSheet(
        scanEnabled: false,
        onManual: () => manualCalled = true,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter manually'));
    await tester.pumpAndSettle();
    expect(manualCalled, isTrue);
  });
}
