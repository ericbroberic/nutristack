import 'package:flutter/widgets.dart';

import 'label_detector.dart';

/// Outcome of starting the camera + image stream.
class CameraStartResult {
  const CameraStartResult.ok()
      : denied = false,
        unavailableReason = null;
  const CameraStartResult.denied()
      : denied = true,
        unavailableReason = null;
  const CameraStartResult.unavailable(String reason)
      : denied = false,
        unavailableReason = reason;

  final bool denied;
  final String? unavailableReason;

  bool get ok => !denied && unavailableReason == null;
}

/// Abstraction over the platform pieces — request camera permission,
/// initialize the camera controller, hook its image stream into the supplied
/// `LabelDetector`. The pure-Dart `ScannerController` depends only on this
/// interface, which keeps it testable without the `camera` plugin.
abstract class ScannerCameraSession {
  Future<CameraStartResult> start(LabelDetector detector);
  Future<void> stop();

  /// Builds the live camera preview widget (or a placeholder, on web /
  /// before start). The screen mounts this so platform-specific types like
  /// `CameraController` stay encapsulated in the IO implementation.
  Widget buildPreview();
}

/// Default factory. The real implementation lives in
/// `scanner_camera_session_io.dart`; the web stub returns an
/// always-unavailable session.
ScannerCameraSession defaultScannerCameraSession() => _kDefault();

ScannerCameraSession Function() _kDefault =
    () => const _UnavailableSession('Scanning is only available on iOS or Android.');

/// Override the default factory used by `ScannerController` when no explicit
/// session is supplied. Used by the IO entry point and by tests.
void registerScannerCameraSessionFactory(ScannerCameraSession Function() f) {
  _kDefault = f;
}

class _UnavailableSession implements ScannerCameraSession {
  const _UnavailableSession(this.reason);
  final String reason;

  @override
  Future<CameraStartResult> start(LabelDetector detector) async =>
      CameraStartResult.unavailable(reason);

  @override
  Future<void> stop() async {}

  @override
  Widget buildPreview() => const SizedBox.shrink();
}
