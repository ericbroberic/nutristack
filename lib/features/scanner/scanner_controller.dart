import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/parse_result.dart';
import 'services/label_detector.dart';
import 'services/scanner_camera_session.dart';

sealed class ScanStage {
  const ScanStage();
}

class Initializing extends ScanStage {
  const Initializing();
}

class Aiming extends ScanStage {
  const Aiming();
}

class Locked extends ScanStage {
  const Locked(this.preview);
  final ParseResult preview;
}

class Captured extends ScanStage {
  const Captured(this.result);
  final ParseResult result;
}

class CameraDenied extends ScanStage {
  const CameraDenied();
}

class CameraUnavailable extends ScanStage {
  const CameraUnavailable(this.reason);
  final String reason;
}

class ScanState {
  const ScanState({required this.stage, this.transientMessage});

  final ScanStage stage;

  /// One-shot message the screen should surface (e.g., "Couldn't read a
  /// label"). The screen consumes it via `ref.listen` and then calls
  /// `clearTransientMessage()` so the same string isn't shown twice.
  final String? transientMessage;

  ScanState copyWith({ScanStage? stage, String? transientMessage}) =>
      ScanState(
        stage: stage ?? this.stage,
        transientMessage: transientMessage,
      );
}

class ScannerController extends StateNotifier<ScanState> {
  ScannerController({
    ScannerCameraSession? session,
    LabelDetector? detector,
    Duration captureDelay = const Duration(milliseconds: 500),
    Timer Function(Duration, void Function())? timerFactory,
  })  : _session = session ?? defaultScannerCameraSession(),
        _detector = detector ?? LabelDetector(),
        _captureDelay = captureDelay,
        _timerFactory = timerFactory ?? Timer.new,
        super(const ScanState(stage: Initializing()));

  final ScannerCameraSession _session;
  final LabelDetector _detector;
  final Duration _captureDelay;
  final Timer Function(Duration, void Function()) _timerFactory;

  StreamSubscription<ParseResult>? _lockedSub;
  Timer? _captureTimer;
  ParseResult? _lockedPreview;

  LabelDetector get detector => _detector;

  Widget buildPreview() => _session.buildPreview();

  Future<void> initialize() async {
    try {
      final outcome = await _session.start(_detector);
      if (!mounted) return;
      if (outcome.denied) {
        state = const ScanState(stage: CameraDenied());
        return;
      }
      final unavailable = outcome.unavailableReason;
      if (unavailable != null) {
        state = ScanState(stage: CameraUnavailable(unavailable));
        return;
      }
      state = const ScanState(stage: Aiming());
      _lockedSub = _detector.locked.listen(_onLocked);
    } catch (e) {
      if (!mounted) return;
      state = ScanState(stage: CameraUnavailable(e.toString()));
    }
  }

  void _onLocked(ParseResult result) {
    if (!mounted) return;
    if (state.stage is Captured) return;
    if (_lockedPreview == null || !_sameAsPreview(result)) {
      _lockedPreview = result;
      state = ScanState(stage: Locked(result));
      _captureTimer?.cancel();
      _captureTimer = _timerFactory(_captureDelay, () {
        if (!mounted) return;
        final preview = _lockedPreview;
        if (preview != null) {
          state = ScanState(stage: Captured(preview));
        }
      });
    }
  }

  bool _sameAsPreview(ParseResult result) {
    final prev = _lockedPreview;
    if (prev == null) return false;
    const required = [
      'calories',
      'total_fat_g',
      'total_carbs_g',
      'protein_g',
      'sodium_mg',
      'serving_size_amount',
      'serving_size_unit',
    ];
    for (final id in required) {
      if (prev.fields[id] != result.fields[id]) return false;
    }
    return true;
  }

  void shutterPressed() {
    if (!mounted) return;
    final latest = _detector.latest.value;
    if (latest == null || !latest.parseSucceeded) {
      state = state.copyWith(
        transientMessage:
            "Couldn't read a label — try again, or enter values manually.",
      );
      return;
    }
    _captureTimer?.cancel();
    state = ScanState(stage: Captured(latest));
  }

  void clearTransientMessage() {
    if (!mounted) return;
    if (state.transientMessage == null) return;
    state = ScanState(stage: state.stage);
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    _lockedSub?.cancel();
    unawaited(_session.stop());
    unawaited(_detector.dispose());
    super.dispose();
  }
}

/// Listenable that surfaces the latest in-flight `ParseResult` for the
/// detection-frame chrome to consume without watching the controller (which
/// would rebuild the entire screen on every frame).
final scannerLatestProvider = Provider.autoDispose<ValueListenable<ParseResult?>>(
  (ref) => ref.watch(scannerControllerProvider.notifier).detector.latest,
);

final scannerControllerProvider =
    StateNotifierProvider.autoDispose<ScannerController, ScanState>(
  (ref) => ScannerController(),
);
