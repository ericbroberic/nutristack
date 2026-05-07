import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/meals/widgets/add_component_sheet.dart';
import 'package:nutristack/theme/ns_theme.dart';

void main() {
  testWidgets('renders two rows: From your foods, Scan a label',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () => AddComponentSheet.show(ctx),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Add to this meal'), findsOneWidget);
    expect(find.text('From your foods'), findsOneWidget);
    expect(find.text('Scan a label'), findsOneWidget);
  });

  testWidgets('tapping From your foods pops with fromFoods choice',
      (tester) async {
    AddComponentChoice? choice;
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                choice = await AddComponentSheet.show(ctx);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('From your foods'));
    await tester.pumpAndSettle();
    expect(choice, AddComponentChoice.fromFoods);
  });

  testWidgets('tapping Scan a label pops with scan choice', (tester) async {
    AddComponentChoice? choice;
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                choice = await AddComponentSheet.show(ctx);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scan a label'));
    await tester.pumpAndSettle();
    expect(choice, AddComponentChoice.scan);
  });
}
