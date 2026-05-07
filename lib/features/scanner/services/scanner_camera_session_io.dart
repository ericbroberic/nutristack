import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'camera_recognizer.dart';
import 'label_detector.dart';
import 'scanner_camera_session.dart';

/// Mobile (iOS / Android) `ScannerCameraSession`. Requests the camera,
/// initializes a `CameraController`, hooks its image stream into the
/// supplied `LabelDetector` via `CameraRecognizer`.
class MobileScannerCameraSession implements ScannerCameraSession {
  MobileScannerCameraSession({
    Future<List<CameraDescription>> Function()? availableCamerasFn,
    CameraRecognizer? recognizer,
  })  : _availableCameras = availableCamerasFn ?? availableCameras,
        _recognizer = recognizer ?? CameraRecognizer();

  final Future<List<CameraDescription>> Function() _availableCameras;
  final CameraRecognizer _recognizer;

  CameraController? _camera;
  bool _streaming = false;
  LabelDetector? _detector;

  @override
  Widget buildPreview() {
    final c = _camera;
    if (c == null || !c.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: c.value.previewSize?.height ?? 0,
        height: c.value.previewSize?.width ?? 0,
        child: CameraPreview(c),
      ),
    );
  }

  @override
  Future<CameraStartResult> start(LabelDetector detector) async {
    _detector = detector;
    List<CameraDescription> cameras;
    try {
      cameras = await _availableCameras();
    } on CameraException catch (e) {
      if (_isPermissionError(e)) {
        return const CameraStartResult.denied();
      }
      return CameraStartResult.unavailable(e.description ?? e.code);
    } on PlatformException catch (e) {
      return CameraStartResult.unavailable(e.message ?? e.code);
    }

    if (cameras.isEmpty) {
      return const CameraStartResult.unavailable(
        'No camera available on this device.',
      );
    }

    final back = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      back,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );

    try {
      await controller.initialize();
    } on CameraException catch (e) {
      await controller.dispose();
      if (_isPermissionError(e)) {
        return const CameraStartResult.denied();
      }
      return CameraStartResult.unavailable(e.description ?? e.code);
    }

    _camera = controller;

    final sensorOrientation = back.sensorOrientation;
    await controller.startImageStream((CameraImage frame) {
      _onFrame(frame, sensorOrientation);
    });
    _streaming = true;

    return const CameraStartResult.ok();
  }

  bool _isPermissionError(CameraException e) {
    final c = e.code.toLowerCase();
    return c.contains('permission') ||
        c.contains('access') ||
        c == 'cameraaccessdenied' ||
        c == 'cameraaccessdeniedwithoutprompt' ||
        c == 'cameraaccessrestricted';
  }

  bool _processing = false;

  Future<void> _onFrame(CameraImage frame, int sensorOrientation) async {
    if (_processing) return;
    final detector = _detector;
    if (detector == null) return;
    _processing = true;
    try {
      final recognized = await _recognizer.recognize(frame, sensorOrientation);
      if (recognized.text.isEmpty) return;
      detector.processRecognizedText(
        recognized.text,
        blockConfidences: recognized.blockConfidences,
      );
    } catch (_) {
      // Frame-level errors are non-fatal — the user keeps aiming.
    } finally {
      _processing = false;
    }
  }

  @override
  Future<void> stop() async {
    final c = _camera;
    if (c != null) {
      if (_streaming) {
        try {
          await c.stopImageStream();
        } catch (_) {}
      }
      try {
        await c.dispose();
      } catch (_) {}
    }
    _camera = null;
    _streaming = false;
    await _recognizer.dispose();
  }
}

/// Install the mobile factory as the default. Called from `main.dart` on
/// iOS/Android startup so `ScannerController()` (no explicit session) wires
/// up the real camera path.
void registerMobileScannerCameraSession() {
  registerScannerCameraSessionFactory(MobileScannerCameraSession.new);
}
