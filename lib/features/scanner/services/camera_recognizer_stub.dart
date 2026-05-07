import 'dart:async';

/// Web stub. The `google_mlkit_text_recognition` and `camera` plugins do not
/// run on web, so the scanner overlay surfaces an unsupported-state message.
class CameraRecognizer {
  CameraRecognizer();

  static const bool isSupported = false;

  /// Always throws — callers should gate on `isSupported`.
  Future<RecognizedFrame> recognize(
    Object cameraImage,
    int sensorOrientationDegrees,
  ) {
    throw UnsupportedError(
      'Camera-based OCR is not available on this platform.',
    );
  }

  Future<void> dispose() async {}
}

class RecognizedFrame {
  const RecognizedFrame({
    required this.text,
    required this.blockConfidences,
  });

  final String text;
  final Map<String, double> blockConfidences;
}
