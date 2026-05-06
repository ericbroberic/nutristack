import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/app.dart';
import 'package:nutristack/data/auth/auth_controller.dart';
import 'package:nutristack/data/auth/auth_repository.dart';
import 'package:nutristack/data/auth/mock_session.dart';
import 'package:nutristack/theme/ns_theme.dart';
import 'package:nutristack/theme/ns_tokens.dart';

class _StubRepo extends AuthRepository {
  final _ctrl = StreamController<MockSession?>.broadcast();

  @override
  Future<MockSession> signIn() async => throw UnsupportedError('stub');

  @override
  Future<void> signOut() async {}

  @override
  Stream<MockSession?> authStateChanges() => _ctrl.stream;

  @override
  MockSession? get currentSession => null;
}

void main() {
  testWidgets('NS theme bg token resolves', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NSTheme.light(),
        home: Builder(
          builder: (ctx) {
            final tokens = ctx.ns;
            return Scaffold(
              backgroundColor: tokens.bg,
              body: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets('NutriStackApp builds without error', (
    WidgetTester tester,
  ) async {
    final stub = _StubRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(stub)],
        child: const NutriStackApp(),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
