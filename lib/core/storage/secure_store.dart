import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The auth token lives in the platform keystore, never in plain prefs.
class SecureStore {
  SecureStore(this._storage, this._prefs);

  final FlutterSecureStorage _storage;
  final SharedPreferences _prefs;

  static const _tokenKey = 'auth_token';

  /// Key the previous app version stored the token under (plain prefs).
  static const _legacyTokenKey = 'token';

  String? _cached;

  Future<String?> readToken() async {
    if (_cached != null) return _cached;

    _cached = await _storage.read(key: _tokenKey);
    if (_cached != null && _cached!.isNotEmpty) return _cached;

    // One-time move from the old app so signed-in students stay signed in.
    final legacy = _prefs.getString(_legacyTokenKey);
    if (legacy != null && legacy.isNotEmpty) {
      await writeToken(legacy);
      await _prefs.remove(_legacyTokenKey);
      return legacy;
    }
    return null;
  }

  Future<void> writeToken(String token) async {
    _cached = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _cached = null;
    await _storage.delete(key: _tokenKey);
    await _prefs.remove(_legacyTokenKey);
  }
}
