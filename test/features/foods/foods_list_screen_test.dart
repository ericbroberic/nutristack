import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/foods/food_form_screen.dart';
import 'package:nutristack/features/foods/foods_list_screen.dart';
import 'package:nutristack/features/foods/widgets/add_food_sheet.dart';
import 'package:nutristack/features/scanner/scanner_screen.dart';

import '_helpers.dart';

void main() {
  testWidgets('shows "No foods yet" empty state when repo is empty',
      (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('No foods yet.'), findsOneWidget);
    expect(find.text('Add one to get started.'), findsOneWidget);
  });

  testWidgets('renders foods with name + kcal from repository', (tester) async {
    final repo = makeRepo(
      seed: [
        seedJson(id: 1, name: 'Greek Yogurt', calories: 110),
        seedJson(
          id: 2,
          name: 'Oatmeal',
          calories: 200,
          updatedAt: '2026-04-27T00:00:00.000Z',
        ),
      ],
    );
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Greek Yogurt'), findsOneWidget);
    expect(find.text('Oatmeal'), findsOneWidget);
    expect(find.text('110'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('search filters case-insensitively on name and brand',
      (tester) async {
    final repo = makeRepo(
      seed: [
        seedJson(id: 1, name: 'Greek Yogurt', brand: 'Chobani'),
        seedJson(id: 2, name: 'Oatmeal', brand: 'Quaker'),
        seedJson(id: 3, name: 'Almond Milk', brand: 'Silk'),
      ],
    );
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).first;
    await tester.enterText(field, 'CHOBA');
    await tester.pumpAndSettle();

    expect(find.text('Greek Yogurt'), findsOneWidget);
    expect(find.text('Oatmeal'), findsNothing);
    expect(find.text('Almond Milk'), findsNothing);
  });

  testWidgets('search non-match shows "No foods match" empty state',
      (tester) async {
    final repo = makeRepo(
      seed: [seedJson(id: 1, name: 'Greek Yogurt')],
    );
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).first;
    await tester.enterText(field, 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('No foods match "zzz".'), findsOneWidget);
    // The empty-repo state should not be shown.
    expect(find.text('No foods yet.'), findsNothing);
  });

  testWidgets('FAB opens the add-food sheet', (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Add a food'), findsNothing);

    // The FAB has a + icon — find by InkWell parent of the icon, simpler:
    // find the AddFoodSheet's open path via the + icon.
    final fab = find.byIcon(Icons.add).evaluate().isNotEmpty
        ? find.byIcon(Icons.add)
        : find.byWidgetPredicate(
            (w) => w is Icon && w.size == 26 && w.color == Colors.white,
          );
    await tester.tap(fab.first);
    await tester.pumpAndSettle();

    expect(find.byType(AddFoodSheet), findsOneWidget);
    expect(find.text('Add a food'), findsOneWidget);
    expect(find.text('Scan a label'), findsOneWidget);
    expect(find.text('Enter manually'), findsOneWidget);
  });

  testWidgets('"Enter manually" pushes FoodFormScreen', (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(wrapApp(child: const FoodsListScreen(), repo: repo));
    await tester.pumpAndSettle();

    final fab = find.byWidgetPredicate(
      (w) => w is Icon && w.size == 26 && w.color == Colors.white,
    );
    await tester.tap(fab.first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enter manually'));
    await tester.pumpAndSettle();

    expect(find.byType(FoodFormScreen), findsOneWidget);
    expect(find.text('Add food'), findsOneWidget); // form header
  });

  testWidgets('tapping "Scan a label" pushes ScannerScreen', (tester) async {
    final repo = makeRepo();
    await tester.pumpWidget(
      wrapApp(child: const FoodsListScreen(), repo: repo),
    );
    await tester.pumpAndSettle();

    final fab = find.byWidgetPredicate(
      (w) => w is Icon && w.size == 26 && w.color == Colors.white,
    );
    await tester.tap(fab.first);
    await tester.pumpAndSettle();

    // The row is enabled in Phase 3 — no Opacity(0.4) wrapper.
    final scanText = find.text('Scan a label');
    expect(scanText, findsOneWidget);
    final ignoring = find.ancestor(
      of: scanText,
      matching:
          find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring),
    );
    expect(ignoring, findsNothing);

    await tester.tap(scanText);
    await tester.pump(); // sheet pops + scanner pushes
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ScannerScreen), findsOneWidget);
  });
}
