/// Tolerant readers for the API's JSON: the backend mixes ints and strings,
/// booleans and 0/1, and sometimes omits keys.
extension JsonX on Map<String, dynamic> {
  int integer(String key, {int fallback = 0, String? fallbackKey}) {
    final value = this[key] ?? (fallbackKey != null ? this[fallbackKey] : null);
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}') ?? fallback;
  }

  int? integerOrNull(String key) {
    final value = this[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  double decimal(String key, {double fallback = 0}) {
    final value = this[key];
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? fallback;
  }

  String string(String key, {String fallback = ''}) {
    final value = this[key];
    if (value == null) return fallback;
    return value.toString();
  }

  String? stringOrNull(String key) {
    final value = this[key];
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  bool boolean(String key, {bool fallback = false}) {
    final value = this[key];
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return fallback;
  }

  DateTime? date(String key) {
    final value = this[key];
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  Map<String, dynamic> object(String key) {
    final value = this[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  List<Map<String, dynamic>> list(String key) {
    final value = this[key];
    if (value is! List) return const [];
    return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
}
