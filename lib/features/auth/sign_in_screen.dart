import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/auth/auth_controller.dart';
import '../../theme/ns_shadows.dart';
import '../../theme/ns_tokens.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    final ns = context.ns;
    final isSigningIn = state is SigningIn;

    ref.listen<AuthScreenState>(authControllerProvider, (_, next) {
      if (next is AuthFailed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.message,
              style: TextStyle(
                color: ns.fg1,
                fontFamily: 'InterTight',
                fontSize: 14,
                fontVariations: const [FontVariation('wght', 400)],
              ),
            ),
            backgroundColor: ns.bgElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: ns.hairline),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: ns.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LogoMark(ns: ns),
                    const SizedBox(height: 26),
                    Text(
                      'NutriStack',
                      style: TextStyle(
                        fontFamily: 'Fraunces',
                        fontSize: 34,
                        fontVariations: const [
                          FontVariation('opsz', 144),
                          FontVariation('wght', 500),
                        ],
                        letterSpacing: -0.68,
                        color: ns.fg1,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: Text(
                        'Scan a nutrition label. Build a meal. See your day.',
                        style: TextStyle(
                          fontFamily: 'InterTight',
                          fontSize: 15,
                          fontVariations: const [FontVariation('wght', 400)],
                          color: ns.fg2,
                          height: 1.45,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Semantics(
                    button: true,
                    label: 'Continue',
                    child: _ContinueButton(
                      ns: ns,
                      isLoading: isSigningIn,
                      onTap: isSigningIn
                          ? null
                          : () => ref
                              .read(authControllerProvider.notifier)
                              .signIn(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Text(
                      'Your foods, meals, and plans are private to your account. We don’t share or sell any tracked data.',
                      style: TextStyle(
                        fontFamily: 'InterTight',
                        fontSize: 11.5,
                        fontVariations: const [FontVariation('wght', 400)],
                        color: ns.fg3,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.ns});
  final NSTokens ns;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ns.brand,
        borderRadius: BorderRadius.circular(22),
        boxShadow: ns.isDark ? NSShadows.fabDark : NSShadows.level3Light,
      ),
      child: SizedBox(
        width: 88,
        height: 88,
        child: Center(
          child: SvgPicture.asset(
            'assets/logo/logo-mark.svg',
            width: 60,
            height: 60,
          ),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.ns,
    required this.isLoading,
    required this.onTap,
  });

  final NSTokens ns;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          decoration: BoxDecoration(
            color: ns.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: ns.borderStrong),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14.5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading) ...[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(ns.fg1),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  isLoading ? 'Signing in…' : 'Continue',
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 15,
                    fontVariations: const [FontVariation('wght', 600)],
                    color: ns.fg1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
