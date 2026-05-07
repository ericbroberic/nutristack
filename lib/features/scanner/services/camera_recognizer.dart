// Conditional facade: real implementation on iOS/Android (uses ML Kit), web
// stub that throws on use. The pattern matches first-party Flutter packages
// like `path_provider` and `firebase_core`.
export 'camera_recognizer_stub.dart'
    if (dart.library.io) 'camera_recognizer_io.dart';
