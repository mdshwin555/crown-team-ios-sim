import 'dart:math';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The id the backend binds each account to.
///
/// Must produce exactly what the previous app version sent
/// (`android-<ANDROID_ID>`, `ios-<identifierForVendor>`), otherwise every
/// existing student would be rejected as "logging in from another device".
class DeviceIdService {
  DeviceIdService(this._prefs);

  final SharedPreferences _prefs;
  String? _cached;

  static const _fallbackKey = 'device_fallback_id';

  Future<String> id() async {
    if (_cached != null) return _cached!;
    _cached = await _resolve();
    return _cached!;
  }

  Future<String> _resolve() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final id = await const AndroidId().getId();
        if (id != null && id.isNotEmpty) return 'android-$id';
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final id = (await DeviceInfoPlugin().iosInfo).identifierForVendor;
        if (id != null && id.isNotEmpty) return 'ios-$id';
      }
    } catch (_) {
      // Fall through to a persisted random id.
    }

    // Web and desktop builds (testing only): stable per install.
    final stored = _prefs.getString(_fallbackKey);
    if (stored != null) return stored;
    final random = Random.secure();
    final generated = 'web-${List.generate(16, (_) => random.nextInt(16).toRadixString(16)).join()}';
    await _prefs.setString(_fallbackKey, generated);
    return generated;
  }
}
