import 'package:flutter/material.dart';

import 'theme/ns_theme.dart';
import 'theme/ns_tokens.dart';

class NutriStackApp extends StatelessWidget {
  const NutriStackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriStack',
      theme: NSTheme.light(),
      darkTheme: NSTheme.dark(),
      themeMode: ThemeMode.system,
      home: const _BootstrapHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _BootstrapHome extends StatelessWidget {
  const _BootstrapHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.ns.bg,
      body: const SizedBox.expand(),
    );
  }
}
