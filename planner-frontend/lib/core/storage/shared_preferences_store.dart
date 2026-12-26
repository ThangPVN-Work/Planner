import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preferences_store.dart';

final class SharedPreferencesStore implements PreferencesStore {
  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  static const Set<String> _forbiddenKeys = {
    'id_token',
    'refresh_token',
    'access_token',
    'invitation_token',
  };

  void _guardKey(String key) {
    final normalized = key.trim().toLowerCase();
    if (_forbiddenKeys.contains(normalized) || normalized.contains('token')) {
      throw ArgumentError(AppStrings.appSensitiveTokensMustNeverBeStoredIn);
    }
  }

  @override
  Future<String?> getString(String key) async {
    _guardKey(key);
    return (await _instance()).getString(key);
  }

  @override
  Future<void> setString(String key, String value) async {
    _guardKey(key);
    await (await _instance()).setString(key, value);
  }

  @override
  Future<bool?> getBool(String key) async {
    _guardKey(key);
    return (await _instance()).getBool(key);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _guardKey(key);
    await (await _instance()).setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    _guardKey(key);
    await (await _instance()).remove(key);
  }
}
