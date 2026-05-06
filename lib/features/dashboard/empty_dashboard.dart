// Phase 1 placeholder — replaced by Dashboard in Phase 6.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/auth_controller.dart';
import '../../theme/ns_tokens.dart';

class EmptyDashboardScreen extends ConsumerWidget {
  const EmptyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.ns.bg,
      body: SafeArea(
        child: Center(
          child: TextButton(
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            child: const Text('Sign out'),
          ),
        ),
      ),
    );
  }
}
