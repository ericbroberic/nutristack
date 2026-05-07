import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/parse_result.dart';
import 'label_parser.dart';

/// Pure-Dart kernel that turns an OCR-text stream into `ParseResult`s, with
/// frame-rate throttling and a stability detector.
///
/// **No imports of `camera` or `google_mlkit_text_recognition`.** The platform
/// piece (camera frames → recognized text) lives in `camera_recognizer.dart`,
/// which is conditionally imported. Tests drive this kernel directly via
/// `processRecognizedText`.
class LabelDetector {
  LabelDetector({
    LabelParser parser = const LabelParser(),
    this.stabilityWindow = const Duration(milliseconds: 500),
    this.frameStrideMs = 200,
    DateTime Function()? clock,
  })  : _parser = parser,
        _clock = clock ?? DateTime.now;

  final LabelParser _parser;
  final Duration stabilityWindow;
  final int frameStrideMs;
  final DateTime Function() _clock;

  final ValueNotifier<ParseResult?> _latest = ValueNotifier<ParseResult?>(null);
  final StreamController<ParseResult> _locked =
      StreamController<ParseResult>.broadcast();

  ParseResult? _previous;
  DateTime? _previousAt;
  DateTime? _lastProcessedAt;
  bool _disposed = false;

  ValueListenable<ParseResult?> get latest => _latest;
  Stream<ParseResult> get locked => _locked.stream;

  /// Feed already-recognized OCR text. Internally throttles to `frameStrideMs`,
  /// runs the parser, updates `latest`, and emits on `locked` when the parse
  /// matches the previous result on the required-field set within
  /// `stabilityWindow`.
  ///
  /// Returns the produced `ParseResult` (post-throttle), or `null` if the
  /// frame was dropped.
  ParseResult? processRecognizedText(
    String text, {
    Map<String, double>? blockConfidences,
    DateTime? at,
  }) {
    if (_disposed) return null;
    final now = at ?? _clock();
    if (_lastProcessedAt != null) {
      final elapsed = now.difference(_lastProcessedAt!).inMilliseconds;
      if (elapsed < frameStrideMs) return null;
    }
    _lastProcessedAt = now;

    final result = _parser.parse(text, blockConfidences: blockConfidences);
    _latest.value = result;

    if (!result.parseSucceeded) {
      _previous = null;
      _previousAt = null;
      return result;
    }

    if (_previous != null && _previousAt != null) {
      final dt = now.difference(_previousAt!);
      if (dt <= stabilityWindow && _sameRequired(_previous!, result)) {
        _locked.add(result);
      }
    }
    _previous = result;
    _previousAt = now;
    return result;
  }

  static const _requiredKeys = <String>[
    'calories',
    'total_fat_g',
    'total_carbs_g',
    'protein_g',
    'sodium_mg',
    'serving_size_amount',
    'serving_size_unit',
  ];

  bool _sameRequired(ParseResult a, ParseResult b) {
    for (final id in _requiredKeys) {
      final av = a.fields[id];
      final bv = b.fields[id];
      if (av == null || bv == null) return false;
      if (av != bv) return false;
    }
    return true;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _latest.dispose();
    await _locked.close();
  }
}
