import 'package:flutter/material.dart';

import 'features/auth/auth_gate.dart';
import 'theme/ns_theme.dart';

class NutriStackApp extends StatelessWidget {
  const NutriStackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriStack',
      theme: NSTheme.light(),
      darkTheme: NSTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}
