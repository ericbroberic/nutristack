class Profile {
  const Profile({
    required this.id,
    required this.authUid,
    required this.googleSub,
    required this.email,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.locale,
    this.avatarUrl,
    required this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as int,
        authUid: j['auth_uid'] as String,
        googleSub: j['google_sub'] as String,
        email: j['email'] as String,
        displayName: j['display_name'] as String,
        firstName: j['first_name'] as String?,
        lastName: j['last_name'] as String?,
        locale: j['locale'] as String?,
        avatarUrl: j['avatar_url'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
      );

  final int id;
  final String authUid;
  final String googleSub;
  final String email;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? locale;
  final String? avatarUrl;
  final DateTime createdAt;
}
