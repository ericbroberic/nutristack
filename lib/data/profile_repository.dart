import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/profile.dart';
import 'models/user_settings.dart';

class ProfileRepository {
  ProfileRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Profile? _profileCache;
  UserSettings? _settingsCache;

  Future<Profile> fetchCurrentProfile() async {
    if (_profileCache != null) return _profileCache!;
    final raw = await _bundle.loadString('assets/mock_data/profile.json');
    return _profileCache = Profile.fromJson(
      json.decode(raw) as Map<String, dynamic>,
    );
  }

  Future<UserSettings> fetchCurrentUserSettings() async {
    if (_settingsCache != null) return _settingsCache!;
    final raw = await _bundle.loadString('assets/mock_data/user_settings.json');
    return _settingsCache = UserSettings.fromJson(
      json.decode(raw) as Map<String, dynamic>,
    );
  }
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((_) => ProfileRepository());
