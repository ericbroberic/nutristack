import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/scanner/services/scanner_camera_session_register.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerDefaultScannerCameraSession();
  runApp(const ProviderScope(child: NutriStackApp()));
}
