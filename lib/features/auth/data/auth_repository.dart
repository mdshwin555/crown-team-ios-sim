import '../../../core/device/device_id_service.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/app_user.dart';
import '../../../core/utils/json_x.dart';

class OtpRequest {
  const OtpRequest({required this.phone, required this.smsSent, this.testOtp});

  /// The number as the server stored it (normalised).
  final String phone;
  final bool smsSent;

  /// Only filled by a local backend (CROWN_EXPOSE_TEST_OTP=true); null in production.
  final String? testOtp;

  factory OtpRequest.fromResponse(Map<String, dynamic> response, String fallbackPhone) {
    final data = response.object('data');
    return OtpRequest(
      phone: data.stringOrNull('phone') ?? fallbackPhone,
      smsSent: data.boolean('otp_sent', fallback: true),
      testOtp: data.stringOrNull('test_otp'),
    );
  }
}

class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AppUser user;
}

class AuthRepository {
  AuthRepository(this._api, this._deviceIds);

  final ApiClient _api;
  final DeviceIdService _deviceIds;

  Future<OtpRequest> requestLoginOtp(String phone) async {
    final response = await _api.post(ApiEndpoints.login, body: {'phone': phone, 'device_id': await _deviceIds.id()});
    return OtpRequest.fromResponse(response, phone);
  }

  Future<OtpRequest> register({
    required String name,
    required String phone,
    String? university,
    DateTime? dob,
  }) async {
    final response = await _api.post(ApiEndpoints.register, body: {
      'name': name,
      'phone': phone,
      'device_id': await _deviceIds.id(),
      if (university != null && university.isNotEmpty) 'university': university,
      if (dob != null) 'dob': '${dob.year}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}',
    });
    return OtpRequest.fromResponse(response, phone);
  }

  Future<AuthResult> verify(String phone, String otp) async {
    final response = await _api.post(ApiEndpoints.verifyOtp, body: {
      'phone': phone,
      'otp': otp,
      'device_id': await _deviceIds.id(),
    });
    final data = response.object('data');
    final token = data.stringOrNull('token');
    if (token == null) {
      throw ApiException(response.string('message', fallback: 'تعذّر تسجيل الدخول'));
    }
    return AuthResult(token: token, user: AppUser.fromJson(data.object('user')));
  }
}
