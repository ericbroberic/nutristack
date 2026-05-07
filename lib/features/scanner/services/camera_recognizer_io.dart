import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Output of one ML Kit pass on a `CameraImage`. `text` is the full recognized
/// transcript joined with newlines; `blockConfidences` maps the trimmed,
/// lowercased text of each detected block to its `confidence` (when ML Kit
/// reports one) so the parser can downweight broken lines.
class RecognizedFrame {
  const RecognizedFrame({
    required this.text,
    required this.blockConfidences,
  });

  final String text;
  final Map<String, double> blockConfidences;
}

class CameraRecognizer {
  CameraRecognizer({TextRecognizer? recognizer})
      : _recognizer =
            recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  static const bool isSupported = true;

  Future<RecognizedFrame> recognize(
    Object cameraImage,
    int sensorOrientationDegrees,
  ) async {
    if (cameraImage is! CameraImage) {
      throw ArgumentError(
        'Expected a CameraImage, got ${cameraImage.runtimeType}',
      );
    }
    final input = _toInputImage(cameraImage, sensorOrientationDegrees);
    if (input == null) {
      return const RecognizedFrame(text: '', blockConfidences: {});
    }
    final recognized = await _recognizer.processImage(input);
    final blockConfs = <String, double>{};
    for (final block in recognized.blocks) {
      // ML Kit Flutter doesn't expose a numeric confidence on every platform.
      // We keep the map populated with line keys at the default level so the
      // parser's substring-match path can find them.
      for (final line in block.lines) {
        final key = line.text.trim().toLowerCase();
        if (key.isNotEmpty) {
          blockConfs.putIfAbsent(key, () => 0.9);
        }
      }
    }
    return RecognizedFrame(
      text: recognized.text,
      blockConfidences: blockConfs,
    );
  }

  InputImage? _toInputImage(CameraImage frame, int sensorOrientationDegrees) {
    final rotation = InputImageRotationValue.fromRawValue(
      sensorOrientationDegrees,
    );
    if (rotation == null) return null;

    final rawFormat = frame.format.raw;
    if (rawFormat is! int) return null;
    final format = InputImageFormatValue.fromRawValue(rawFormat);
    if (format == null) return null;

    if (frame.planes.isEmpty) return null;
    final plane = frame.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(frame.width.toDouble(), frame.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
