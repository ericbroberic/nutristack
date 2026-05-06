// `userId` matches `auth_uid` in assets/mock_data/profile.json — the single
// canonical demo identity. Keep these in sync.
class MockSession {
  const MockSession({
    required this.userId,
    required this.email,
    required this.displayName,
  });

  final String userId;
  final String email;
  final String displayName;
}
