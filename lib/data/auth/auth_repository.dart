import 'dart:async';

import 'package:flutter/foundation.dart';

import 'mock_session.dart';

class AuthRepository {
  AuthRepository();

  static const _demoSession = MockSession(
    userId: '00000000-0000-0000-0000-000000000001',
    email: 'demo@nutristack.app',
    displayName: 'Demo User',
  );

  final _controller = StreamController<MockSession?>.broadcast();
  MockSession? _current;

  Future<MockSession> signIn() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _current = _demoSession;
    _controller.add(_current);
    return _current!;
  }

  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  Stream<MockSession?> authStateChanges() => _controller.stream;
  MockSession? get currentSession => _current;

  @visibleForTesting
  Future<void> dispose() => _controller.close();
}
