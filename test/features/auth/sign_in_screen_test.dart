import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/auth/auth_controller.dart';
import 'package:nutristack/data/auth/auth_repository.dart';
import 'package:nutristack/data/auth/mock_session.dart';
import 'package:nutristack/features/auth/sign_in_screen.dart';
import 'package:nutristack/theme/ns_theme.dart';

class _FakeRepo extends AuthRepository {
  final _ctrl = StreamController<MockSession?>.broadcast();

  @override
  Future<MockSession> signIn() async =>
      throw UnsupportedError('not used in widget tests');

  @override
  Future<void> signOut() async {}

  @override
  Stream<MockSession?> authStateChanges() => _ctrl.stream;

  @override
  MockSession? get currentSession => null;
}

class _FakeAuthNotifier extends AuthController {
  bool signInCalled = false;

  @override
  AuthScreenState build() => const Idle();

  @override
  Future<void> signIn() async {
    signInCalled = true;
  }

  void setLoading() => state = const SigningIn();
}

final _fakeRepo = _FakeRepo();

Widget _wrap(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(_fakeRepo),
      ...overrides,
    ],
    child: MaterialApp(
      theme: NSTheme.light(),
      darkTheme: NSTheme.dark(),
      home: child,
    ),
  );
}

void main() {
  testWidgets('sign-in screen shows wordmark', (tester) async {
    await tester.pumpWidget(_wrap(const SignInScreen()));
    expect(find.text('NutriStack'), findsOneWidget);
  });

  testWidgets('sign-in screen shows Continue button', (tester) async {
    await tester.pumpWidget(_wrap(const SignInScreen()));
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('tapping button calls signIn on the controller', (tester) async {
    final notifier = _FakeAuthNotifier();

    await tester.pumpWidget(
      _wrap(
        const SignInScreen(),
        overrides: [
          authControllerProvider.overrideWith(() => notifier),
        ],
      ),
    );

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(notifier.signInCalled, isTrue);
  });

  testWidgets('shows loading indicator when SigningIn state', (tester) async {
    final notifier = _FakeAuthNotifier();

    await tester.pumpWidget(
      _wrap(
        const SignInScreen(),
        overrides: [
          authControllerProvider.overrideWith(() => notifier),
        ],
      ),
    );

    notifier.setLoading();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });
}
