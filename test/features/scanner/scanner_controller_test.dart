import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/scanner/models/parse_result.dart';
import 'package:nutristack/features/scanner/scanner_controller.dart';
import 'package:nutristack/features/scanner/services/label_detector.dart';
import 'package:nutristack/features/scanner/services/label_parser.dart';
import 'package:nutristack/features/scanner/services/scanner_camera_session.dart';

class _FakeSession implements ScannerCameraSession {
  _FakeSession({this.outcome = const CameraStartResult.ok()});
  CameraStartResult outcome;
  bool stopped = false;
  bool started = false;

  @override
  Future<CameraStartResult> start(LabelDetector detector) async {
    started = true;
    return outcome;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }

  @override
  Widget buildPreview() => const SizedBox.shrink();
}

class _FakeParser extends LabelParser {
  _FakeParser(this.fn) : super();
  final ParseResult Function(String) fn;

  @override
  ParseResult parse(String text, {Map<String, double>? blockConfidences}) =>
      fn(text);
}

ParseResult _ok({String calories = '170'}) => ParseResult(
      fields: {
        'calories': calories,
        'total_fat_g': '8',
        'total_carbs_g': '12',
        'protein_g': '22',
        'sodium_mg': '75',
        'serving_size_amount': '1',
        'serving_size_unit': 'cup',
      },
      confidences: const {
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

ParseResult _fail() => ParseResult.empty;

void main() {
  test('initialize transitions to Aiming on success', () async {
    final session = _FakeSession();
    final controller = ScannerController(
      session: session,
      detector: LabelDetector(parser: _FakeParser((_) => _ok())),
    );
    await controller.initialize();
    expect(controller.state.stage, isA<Aiming>());
    expect(session.started, isTrue);
    controller.dispose();
  });

  test('initialize transitions to CameraDenied on permission denial',
      () async {
    final session = _FakeSession(outcome: const CameraStartResult.denied());
    final controller = ScannerController(
      session: session,
      detector: LabelDetector(parser: _FakeParser((_) => _ok())),
    );
    await controller.initialize();
    expect(controller.state.stage, isA<CameraDenied>());
    controller.dispose();
  });

  test('initialize transitions to CameraUnavailable when no cameras',
      () async {
    final session = _FakeSession(
      outcome: const CameraStartResult.unavailable('No camera on this device'),
    );
    final controller = ScannerController(
      session: session,
      detector: LabelDetector(parser: _FakeParser((_) => _ok())),
    );
    await controller.initialize();
    final stage = controller.state.stage;
    expect(stage, isA<CameraUnavailable>());
    expect((stage as CameraUnavailable).reason, contains('No camera'));
    controller.dispose();
  });

  test('Locked → Captured fires after captureDelay', () {
    fakeAsync((async) {
      final session = _FakeSession();
      final detector = LabelDetector(
        parser: _FakeParser((_) => _ok()),
        frameStrideMs: 50,
      );
      final controller = ScannerController(
        session: session,
        detector: detector,
        captureDelay: const Duration(milliseconds: 500),
      );
      controller.initialize();
      async.flushMicrotasks();

      final t0 = DateTime.utc(2026, 5, 6, 12);
      detector.processRecognizedText('frame', at: t0);
      detector.processRecognizedText(
        'frame',
        at: t0.add(const Duration(milliseconds: 100)),
      );
      async.flushMicrotasks();
      expect(controller.state.stage, isA<Locked>());

      async.elapse(const Duration(milliseconds: 500));
      expect(controller.state.stage, isA<Captured>());

      controller.dispose();
    });
  });

  test('shutterPressed forces Captured from latest successful parse',
      () async {
    final session = _FakeSession();
    final detector = LabelDetector(
      parser: _FakeParser((_) => _ok()),
      frameStrideMs: 50,
    );
    final controller = ScannerController(
      session: session,
      detector: detector,
    );
    await controller.initialize();
    detector.processRecognizedText('f', at: DateTime.utc(2026, 5, 6, 12));

    controller.shutterPressed();
    expect(controller.state.stage, isA<Captured>());
    controller.dispose();
  });

  test(
      'shutterPressed surfaces transient message when latest is null '
      'or unsuccessful', () async {
    final session = _FakeSession();
    final detector = LabelDetector(parser: _FakeParser((_) => _fail()));
    final controller = ScannerController(
      session: session,
      detector: detector,
    );
    await controller.initialize();

    controller.shutterPressed();
    expect(controller.state.transientMessage, isNotNull);
    expect(
      controller.state.transientMessage,
      contains("Couldn't read"),
    );
    expect(controller.state.stage, isA<Aiming>());
    controller.dispose();
  });

  test('dispose stops session and detector', () async {
    final session = _FakeSession();
    final controller = ScannerController(
      session: session,
      detector: LabelDetector(parser: _FakeParser((_) => _ok())),
    );
    await controller.initialize();
    controller.dispose();
    // Allow the unawaited stop() future to complete.
    await Future<void>.delayed(Duration.zero);
    expect(session.stopped, isTrue);
  });
}
