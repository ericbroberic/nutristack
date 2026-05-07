// Phase 1 placeholder — replaced by Dashboard in Phase 6.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/auth_controller.dart';
import '../../theme/ns_tokens.dart';
import '../foods/foods_list_screen.dart';
import '../meals/meals_list_screen.dart';

class EmptyDashboardScreen extends ConsumerWidget {
  const EmptyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ns = context.ns;
    return Scaffold(
      backgroundColor: ns.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ns.brand,
                  foregroundColor: ns.fgOnBrand,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FoodsListScreen(),
                    ),
                  );
                },
                child: const Text(
                  'View foods',
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 15,
                    fontVariations: [FontVariation('wght', 600)],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ns.brand,
                  foregroundColor: ns.fgOnBrand,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MealsListScreen(),
                    ),
                  );
                },
                child: const Text(
                  'View meals',
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 15,
                    fontVariations: [FontVariation('wght', 600)],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                child: Text(
                  'Sign out',
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 14,
                    color: ns.fg2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
