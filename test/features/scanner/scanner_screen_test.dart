import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/foods_repository.dart' show foodsRepositoryProvider;
import 'package:nutristack/features/foods/food_form_screen.dart';
import 'package:nutristack/features/scanner/models/parse_result.dart';
import 'package:nutristack/features/scanner/review_form_screen.dart';
import 'package:nutristack/features/scanner/scanner_controller.dart';
import 'package:nutristack/features/scanner/scanner_screen.dart';
import 'package:nutristack/features/scanner/services/label_detector.dart';
import 'package:nutristack/features/scanner/services/label_parser.dart';
import 'package:nutristack/features/scanner/services/scanner_camera_session.dart';
import 'package:nutristack/features/scanner/widgets/detection_frame.dart';
import 'package:nutristack/theme/ns_theme.dart';

import '../foods/_helpers.dart';

class _FakeSession implements ScannerCameraSession {
  _FakeSession({this.outcome = const CameraStartResult.ok()});
  CameraStartResult outcome;

  @override
  Future<CameraStartResult> start(LabelDetector detector) async => outcome;

  @override
  Future<void> stop() async {}

  @override
  Widget buildPreview() => const ColoredBox(color: Color(0xFF243029));
}

class _FakeParser extends LabelParser {
  _FakeParser(this.fn) : super();
  final ParseResult Function(String) fn;
  @override
  ParseResult parse(String text, {Map<String, double>? blockConfidences}) =>
      fn(text);
}

ParseResult _ok() => const ParseResult(
      fields: {
        'name': '',
        'calories': '170',
        'total_fat_g': '8',
        'total_carbs_g': '12',
        'protein_g': '22',
        'sodium_mg': '75',
        'serving_size_amount': '1',
        'serving_size_unit': 'cup',
      },
      confidences: {
        'calories': 0.9,
        'total_fat_g': 0.9,
        'total_carbs_g': 0.9,
        'protein_g': 0.9,
        'sodium_mg': 0.9,
        'serving_size_amount': 0.9,
        'serving_size_unit': 0.9,
      },
      overallConfidence: 0.9,
      rawText: '',
      format: LabelFormat.modernUS,
      parseSucceeded: true,
    );

ScannerController _scannerController({
  required ScannerCameraSession session,
  ParseResult Function(String)? parse,
}) {
  return ScannerController(
    session: session,
    detector: LabelDetector(
      parser: _FakeParser(parse ?? (_) => _ok()),
      frameStrideMs: 50,
    ),
  );
}

Widget _wrap(ScannerController Function() makeController, {Widget? child}) {
  return ProviderScope(
    overrides: [
      foodsRepositoryProvider.overrideWithValue(makeRepo()),
      scannerControllerProvider.overrideWith((ref) => makeController()),
    ],
    child: MaterialApp(
      theme: NSTheme.light(),
      home: child ?? const ScannerScreen(),
    ),
  );
}

void main() {
  testWidgets('renders Aiming chrome with white frame and aim instruction',
      (tester) async {
    final session = _FakeSession();
    await tester.pumpWidget(_wrap(() => _scannerController(session: session)));
    await tester.pump();
    await tester.pump();
    expect(find.text('Point at a nutrition facts label'), findsOneWidget);
    expect(find.byType(DetectionFrame), findsOneWidget);
    final frame = tester.widget<DetectionFrame>(find.byType(DetectionFrame));
    expect(frame.locked, isFalse);
  });

  testWidgets('renders Locked frame in ember', (tester) async {
    final session = _FakeSession();
    final controller = _scannerController(session: session);
    await tester.pumpWidget(_wrap(() => controller));
    await tester.pump();
    await tester.pump();

    final t0 = DateTime.utc(2026, 5, 6, 12);
    controller.detector.processRecognizedText('a', at: t0);
    controller.detector.processRecognizedText(
      'a',
      at: t0.add(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.pump();
    final frame = tester.widget<DetectionFrame>(find.byType(DetectionFrame));
    expect(frame.locked, isTrue);
    expect(find.text('Hold steady…'), findsOneWidget);
  });

  testWidgets('Captured pushReplacement → ReviewFormScreen', (tester) async {
    final session = _FakeSession();
    final controller = _scannerController(session: session);
    await tester.pumpWidget(_wrap(() => controller));
    await tester.pump();
    await tester.pump();

    final t0 = DateTime.utc(2026, 5, 6, 12);
    controller.detector.processRecognizedText('a', at: t0);
    controller.detector.processRecognizedText(
      'a',
      at: t0.add(const Duration(milliseconds: 100)),
    );
    // Manual shutter to bypass the captureDelay wait — same end-state.
    controller.shutterPressed();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewFormScreen), findsOneWidget);
    expect(find.byType(ScannerScreen), findsNothing);
  });

  testWidgets('CameraDenied state hides the shutter and shows the message',
      (tester) async {
    final session = _FakeSession(outcome: const CameraStartResult.denied());
    await tester.pumpWidget(_wrap(() => _scannerController(session: session)));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Camera access is off. Open Settings to enable it.'),
      findsOneWidget,
    );
    // The shutter (camera icon size 28) should not be hit-testable.
    final shutterIcon = find.byWidgetPredicate(
      (w) => w is Icon && w.size == 28,
    );
    expect(shutterIcon, findsNothing);
  });

  testWidgets('manual entry button always pushes FoodFormScreen.create()',
      (tester) async {
    final session = _FakeSession(outcome: const CameraStartResult.denied());
    await tester.pumpWidget(_wrap(() => _scannerController(session: session)));
    await tester.pump();
    await tester.pump();

    // The manual button is the pencilSimple icon size 20.
    final manualIcon = find.byWidgetPredicate(
      (w) => w is Icon && w.size == 20 && w.color == const Color(0xFFFFFFFF),
    );
    expect(manualIcon, findsAtLeastNWidgets(1));
    await tester.tap(manualIcon.last);
    await tester.pumpAndSettle();
    expect(find.byType(FoodFormScreen), findsOneWidget);
  });
}
