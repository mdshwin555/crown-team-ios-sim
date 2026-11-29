import 'package:dio/dio.dart';

/// Every failure that reaches a cubit is one of these, with an Arabic
/// message ready to show to the student.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code, this.fieldErrors = const {}});

  final String message;
  final int? statusCode;

  /// Machine code from the backend, e.g. DEVICE_MISMATCH, ACCOUNT_BLOCKED.
  final String? code;

  final Map<String, List<String>> fieldErrors;

  bool get isNetwork => statusCode == null;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  static const String _offline = 'تعذّر الاتصال بالخادم. تحقق من الإنترنت وحاول مجدداً.';
  static const String _generic = 'حدث خطأ غير متوقع، حاول مرة أخرى.';

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return const ApiException(_offline);
    }

    final data = response.data;
    String? message;
    String? code;
    final fields = <String, List<String>>{};

    if (data is Map) {
      message = data['message']?.toString();
      code = data['code']?.toString();
      final errors = data['errors'];
      if (errors is Map) {
        errors.forEach((key, value) {
          if (value is List) {
            fields[key.toString()] = value.map((v) => v.toString()).toList();
          } else if (value != null) {
            fields[key.toString()] = [value.toString()];
          }
        });
      }
    }

    // Field messages are the most useful thing to show on a 422.
    final firstFieldError = fields.values.expand((v) => v).cast<String?>().firstWhere(
          (v) => v != null && v.isNotEmpty,
          orElse: () => null,
        );

    return ApiException(
      _translate(firstFieldError ?? message, response.statusCode),
      statusCode: response.statusCode,
      code: code,
      fieldErrors: fields,
    );
  }

  /// The backend still answers some errors in English; map the known ones.
  static String _translate(String? message, int? status) {
    const known = {
      'OTP is invalid or expired': 'رمز التحقق غير صالح أو منتهي الصلاحية',
      'User not found with this phone number.': 'لا يوجد حساب بهذا الرقم',
      'Phone number already registered.': 'رقم الهاتف مسجّل مسبقاً',
      'Validation failed': 'البيانات المدخلة غير صحيحة',
      'Unauthenticated.': 'انتهت الجلسة، سجّل الدخول من جديد',
      'Too Many Attempts.': 'محاولات كثيرة، انتظر قليلاً ثم حاول مجدداً',
    };

    if (message != null && message.trim().isNotEmpty) {
      return known[message.trim()] ?? message.trim();
    }

    return switch (status) {
      401 => 'انتهت الجلسة، سجّل الدخول من جديد',
      403 => 'لا تملك صلاحية الوصول',
      404 => 'العنصر غير موجود',
      429 => 'محاولات كثيرة، انتظر قليلاً ثم حاول مجدداً',
      _ when status != null && status >= 500 => 'الخادم غير متاح حالياً، حاول لاحقاً.',
      _ => _generic,
    };
  }

  @override
  String toString() => message;
}
