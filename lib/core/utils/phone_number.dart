import '../config/app_config.dart';

/// Same normalisation as the backend (App\Support\PhoneNumber): Syrian
/// numbers become +9639XXXXXXXX whatever shape the student types.
abstract final class PhoneNumber {
  static String normalize(String input) {
    var s = input.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (s.startsWith('00')) s = '+${s.substring(2)}';

    final local = RegExp(r'^0(9\d{8})$').firstMatch(s);
    if (local != null) return '+963${local.group(1)}';

    final bare = RegExp(r'^(9\d{8})$').firstMatch(s);
    if (bare != null) return '+963${bare.group(1)}';

    final withCode = RegExp(r'^\+?9630?(9\d{8})$').firstMatch(s);
    if (withCode != null) return '+963${withCode.group(1)}';

    return s;
  }

  /// Null when valid, otherwise the message to show under the field.
  static String? validate(String? input) {
    if (input == null || input.trim().isEmpty) return 'رقم الهاتف مطلوب';
    final normalized = normalize(input);
    if (normalized == AppConfig.appleReviewPhone) return null;
    if (!RegExp(r'^\+9639\d{8}$').hasMatch(normalized)) {
      return 'أدخل رقماً سورياً صحيحاً مثل 09XXXXXXXX';
    }
    return null;
  }
}
