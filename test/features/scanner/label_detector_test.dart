import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/features/scanner/models/parse_result.dart';
import 'package:nutristack/features/scanner/services/label_detector.dart';
import 'package:nutristack/features/scanner/services/label_parser.dart';

class _FakeParser extends LabelParser {
  _FakeParser(this.fn) : super();
  final ParseResult Function(String text) fn;
  int callCount = 0;

  @override
  ParseResult parse(
    String ocrText, {
    Map<String, double>? blockConfidences,
  }) {
    callCount++;
    return fn(ocrText);
  }
}

ParseResult _result(
  Map<String, String> fields, {
  bool ok = true,
  double conf = 0.9,
}) =>
    ParseResult(
      fields: fields,
      confidences: {for (final id in fields.keys) id: conf},
      overallConfidence: conf,
      rawText: fields.values.join('\n'),
      format: LabelFormat.modernUS,
      parseSucceeded: ok,
    );

Map<String, String> _required({String calories = '170'}) => {
      'calories': calories,
      'total_fat_g': '8',
      'total_carbs_g': '12',
      'protein_g': '22',
      'sodium_mg': '75',
      'serving_size_amount': '1',
      'serving_size_unit': 'cup',
    };

void main() {
  test('throttles to frameStrideMs', () async {
    final parser = _FakeParser((_) => _result(_required()));
    final detector = LabelDetector(
      parser: parser,
      frameStrideMs: 200,
    );
    addTearDown(detector.dispose);

    final t0 = DateTime.utc(2026, 5, 6, 12);
    for (var i = 0; i < 10; i++) {
      detector.processRecognizedText(
        'frame',
        at: t0.add(Duration(milliseconds: i * 10)), // 10ms apart, 100ms total
      );
    }
    expect(parser.callCount, 1);
  });

  test('emits locked exactly once on stable consecutive parses', () async {
    final parser = _FakeParser((_) => _result(_required()));
    final detector = LabelDetector(parser: parser, frameStrideMs: 200);
    addTearDown(detector.dispose);

    final lockedEvents = <ParseResult>[];
    final sub = detector.locked.listen(lockedEvents.add);
    addTearDown(sub.cancel);

    final t0 = DateTime.utc(2026, 5, 6, 12);
    detector.processRecognizedText('frame', at: t0);
    detector.processRecognizedText(
      'frame',
      at: t0.add(const Duration(milliseconds: 250)),
    );
    await Future<void>.delayed(Duration.zero);
    expect(lockedEvents.length, 1);
  });

  test('does not emit locked on parse drift', () async {
    int call = 0;
    final parser = _FakeParser(
      (_) => _result(_required(calories: call++ == 0 ? '170' : '171')),
    );
    final detector = LabelDetector(parser: parser, frameStrideMs: 200);
    addTearDown(detector.dispose);

    final lockedEvents = <ParseResult>[];
    final sub = detector.locked.listen(lockedEvents.add);
    addTearDown(sub.cancel);

    final t0 = DateTime.utc(2026, 5, 6, 12);
    detector.processRecognizedText('a', at: t0);
    detector.processRecognizedText(
      'b',
      at: t0.add(const Duration(milliseconds: 250)),
    );
    await Future<void>.delayed(Duration.zero);
    expect(lockedEvents, isEmpty);
  });

  test('latest is updated even without a lock', () async {
    final parser = _FakeParser((_) => _result(_required()));
    final detector = LabelDetector(parser: parser, frameStrideMs: 200);
    addTearDown(detector.dispose);

    expect(detector.latest.value, isNull);
    detector.processRecognizedText(
      'frame',
      at: DateTime.utc(2026, 5, 6, 12),
    );
    expect(detector.latest.value, isNotNull);
    expect(detector.latest.value!.fields['calories'], '170');
  });

  test('parseSucceeded:false resets stability and never emits locked',
      () async {
    int call = 0;
    final parser = _FakeParser(
      (_) => _result(_required(), ok: call++ != 1),
    );
    final detector = LabelDetector(parser: parser, frameStrideMs: 100);
    addTearDown(detector.dispose);

    final lockedEvents = <ParseResult>[];
    final sub = detector.locked.listen(lockedEvents.add);
    addTearDown(sub.cancel);

    final t0 = DateTime.utc(2026, 5, 6, 12);
    detector.processRecognizedText('a', at: t0);
    detector.processRecognizedText(
      'b',
      at: t0.add(const Duration(milliseconds: 150)),
    );
    detector.processRecognizedText(
      'c',
      at: t0.add(const Duration(milliseconds: 300)),
    );
    await Future<void>.delayed(Duration.zero);
    // The middle frame failed; stability resets. Two successful frames around
    // a failure cannot lock because they're not consecutive.
    expect(lockedEvents, isEmpty);
  });

  test('dispose is idempotent and stops further processing', () async {
    final parser = _FakeParser((_) => _result(_required()));
    final detector = LabelDetector(parser: parser, frameStrideMs: 100);

    await detector.dispose();
    await detector.dispose(); // second call no-ops

    detector.processRecognizedText(
      'frame',
      at: DateTime.utc(2026, 5, 6, 12),
    );
    expect(parser.callCount, 0);
  });
}
