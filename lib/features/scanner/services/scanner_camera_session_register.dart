// Conditional-import facade for the platform-specific session registration.
// `registerDefaultScannerCameraSession()` is a no-op on web; on iOS/Android
// it installs `MobileScannerCameraSession` as the default factory used by
// `ScannerController` when no explicit session is supplied.
export 'scanner_camera_session_register_stub.dart'
    if (dart.library.io) 'scanner_camera_session_register_io.dart';
