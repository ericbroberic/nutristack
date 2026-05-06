import 'package:flutter_test/flutter_test.dart';
import 'package:nutristack/data/models/profile.dart';

void main() {
  test('Profile.fromJson round-trip', () {
    final json = {
      'id': 1,
      'auth_uid': '00000000-0000-0000-0000-000000000001',
      'google_sub': 'google-sub-123',
      'email': 'user@example.com',
      'display_name': 'Test User',
      'first_name': 'Test',
      'last_name': 'User',
      'locale': 'en',
      'avatar_url': 'https://example.com/avatar.jpg',
      'created_at': '2026-04-26T00:00:00.000Z',
    };

    final profile = Profile.fromJson(json);

    expect(profile.id, 1);
    expect(profile.authUid, '00000000-0000-0000-0000-000000000001');
    expect(profile.googleSub, 'google-sub-123');
    expect(profile.email, 'user@example.com');
    expect(profile.displayName, 'Test User');
    expect(profile.firstName, 'Test');
    expect(profile.lastName, 'User');
    expect(profile.locale, 'en');
    expect(profile.avatarUrl, 'https://example.com/avatar.jpg');
    expect(profile.createdAt, DateTime.parse('2026-04-26T00:00:00.000Z'));
  });

  test('Profile.fromJson handles nullable fields', () {
    final json = {
      'id': 2,
      'auth_uid': '00000000-0000-0000-0000-000000000002',
      'google_sub': 'google-sub-456',
      'email': 'minimal@example.com',
      'display_name': 'Minimal User',
      'first_name': null,
      'last_name': null,
      'locale': null,
      'avatar_url': null,
      'created_at': '2026-04-26T12:00:00.000Z',
    };

    final profile = Profile.fromJson(json);

    expect(profile.firstName, isNull);
    expect(profile.lastName, isNull);
    expect(profile.locale, isNull);
    expect(profile.avatarUrl, isNull);
  });
}
