import 'package:flutter/foundation.dart';

/// Build-time configuration. Override for a local backend with:
///   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8010/api \
///               --dart-define=STORAGE_BASE_URL=http://127.0.0.1:8010/storage
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://crownteamapp.com/api',
  );

  /// Public files (subject and professor images). Lecture PDFs are never
  /// served from here; they come from the authenticated API.
  static const String storageBaseUrl = String.fromEnvironment(
    'STORAGE_BASE_URL',
    defaultValue: 'https://crownteamapp.com/storage',
  );

  static const String telegramHandle = 'Crown_Team1';

  /// App Store review account; the backend accepts it with a fixed OTP.
  static const String appleReviewPhone = '+15555550123';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 60);

  /// Prints every request and response to the console (see ApiLogger). On in
  /// debug builds, off in release; `--dart-define=LOG_NETWORK=false` silences
  /// it, `=true` turns it on in a profile or release build.
  static const bool logNetwork = bool.fromEnvironment('LOG_NETWORK', defaultValue: kDebugMode);
}
