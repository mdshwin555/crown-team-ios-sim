import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/task_alarm.dart';

/// Device-level preferences that do not belong to any account.
class AppPrefs {
  AppPrefs(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingSeen = 'onboarding_seen_v2';
  static const _legacyFirstTime = 'isFirstTime';
  static const _themeMode = 'theme_mode';
  static const _remindersEnabled = 'reminders_enabled';
  static const _lastUser = 'last_user_json';
  static const _legacyCleaned = 'legacy_cache_cleaned_v2';

  bool get onboardingSeen =>
      _prefs.getBool(_onboardingSeen) ?? (_prefs.getBool(_legacyFirstTime) == false);

  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingSeen, true);

  /// 'system' | 'light' | 'dark'
  String get themeMode => _prefs.getString(_themeMode) ?? 'light';

  Future<void> setThemeMode(String value) => _prefs.setString(_themeMode, value);

  bool get remindersEnabled => _prefs.getBool(_remindersEnabled) ?? true;

  /// Tasks marked done from an alarm while offline (written by the alarm's
  /// background isolate); taken once, so they are sent a single time.
  Future<List<int>> takePendingDoneTasks() async {
    await _prefs.reload();
    final ids = _prefs.getStringList(TaskAlarm.pendingDoneKey) ?? const [];
    if (ids.isNotEmpty) await _prefs.remove(TaskAlarm.pendingDoneKey);
    return ids.map(int.tryParse).whereType<int>().toList();
  }

  Future<void> setRemindersEnabled(bool value) => _prefs.setBool(_remindersEnabled, value);

  Map<String, dynamic>? get lastUser {
    final raw = _prefs.getString(_lastUser);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> setLastUser(Map<String, dynamic>? user) => user == null
      ? _prefs.remove(_lastUser)
      : _prefs.setString(_lastUser, jsonEncode(user));

  /// The previous app version cached exams, tasks, reviews and notes under
  /// keys shared by every account on the device. They are dropped once, so
  /// nothing from a previous account can ever show up again.
  Future<void> dropLegacyCaches() async {
    if (_prefs.getBool(_legacyCleaned) == true) return;

    const keep = {'token', _legacyFirstTime, _onboardingSeen, _themeMode, _remindersEnabled, _lastUser};
    for (final key in _prefs.getKeys().toList()) {
      if (!keep.contains(key)) {
        await _prefs.remove(key);
      }
    }
    await _prefs.setBool(_legacyCleaned, true);
  }
}
