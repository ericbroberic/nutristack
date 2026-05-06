import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/auth/auth_controller.dart';
import 'package:nutristack/data/auth/auth_repository.dart';
import 'package:nutristack/data/auth/mock_session.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({required this.behavior});

  final _FakeSignInBehavior behavior;
  final _controller = StreamController<MockSession?>.broadcast();
  MockSession? _session;

  @override
  Future<MockSession> signIn() async {
    switch (behavior) {
      case _FakeSignInBehavior.success:
        const session = MockSession(
          userId: '00000000-0000-0000-0000-000000000001',
          email: 'demo@nutristack.app',
          displayName: 'Demo User',
        );
        _session = session;
        _controller.add(session);
        return session;
      case _FakeSignInBehavior.failure:
        throw Exception('mock failure');
    }
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  @override
  Stream<MockSession?> authStateChanges() => _controller.stream;

  @override
  MockSession? get currentSession => _session;
}

enum _FakeSignInBehavior { success, failure }

ProviderContainer _makeContainer(_FakeSignInBehavior behavior) {
  final repo = _FakeAuthRepository(behavior: behavior);
  return ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
    ],
  );
}

void main() {
  test('signIn success: Idle → SigningIn → SignedIn', () async {
    final container = _makeContainer(_FakeSignInBehavior.success);
    addTearDown(container.dispose);

    expect(container.read(authControllerProvider), isA<Idle>());

    final future = container.read(authControllerProvider.notifier).signIn();

    expect(container.read(authControllerProvider), isA<SigningIn>());

    await future;

    expect(container.read(authControllerProvider), isA<SignedIn>());
  });

  test('signIn failure: → AuthFailed with generic message', () async {
    final container = _makeContainer(_FakeSignInBehavior.failure);
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).signIn();

    final state = container.read(authControllerProvider);
    expect(state, isA<AuthFailed>());
    expect((state as AuthFailed).message, 'Sign-in failed. Please try again.');
  });
}
