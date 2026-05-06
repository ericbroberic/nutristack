import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';
import 'mock_session.dart';

sealed class AuthScreenState {
  const AuthScreenState();
}

class Idle extends AuthScreenState {
  const Idle();
}

class SigningIn extends AuthScreenState {
  const SigningIn();
}

class SignedIn extends AuthScreenState {
  const SignedIn(this.session);
  final MockSession session;
}

class AuthFailed extends AuthScreenState {
  const AuthFailed(this.message);
  final String message;
}

final authRepositoryProvider =
    Provider<AuthRepository>((_) => AuthRepository());

class AuthController extends Notifier<AuthScreenState> {
  @override
  AuthScreenState build() {
    final repo = ref.watch(authRepositoryProvider);
    final sub = repo.authStateChanges().listen((session) {
      state = session == null ? const Idle() : SignedIn(session);
    });
    ref.onDispose(sub.cancel);

    final existing = repo.currentSession;
    return existing == null ? const Idle() : SignedIn(existing);
  }

  Future<void> signIn() async {
    state = const SigningIn();
    try {
      await ref.read(authRepositoryProvider).signIn();
      // SignedIn arrives via the auth stream listener.
    } catch (_) {
      state = const AuthFailed('Sign-in failed. Please try again.');
    }
  }

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthScreenState>(AuthController.new);
