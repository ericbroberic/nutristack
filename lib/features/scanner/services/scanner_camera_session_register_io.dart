import 'scanner_camera_session_io.dart';

/// iOS/Android build: install the real camera session as the default.
void registerDefaultScannerCameraSession() {
  registerMobileScannerCameraSession();
}
