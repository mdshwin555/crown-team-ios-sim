import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../device/device_id_service.dart';
import '../storage/secure_store.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';
import 'api_logger.dart';

/// Called when the server says the session is gone (401) or the account was
/// blocked (403 ACCOUNT_BLOCKED). The session layer signs the user out.
typedef SessionExpiredHandler = Future<void> Function(ApiException reason);

/// The app's single way to reach the backend. Every repository goes through
/// it, with paths from [ApiEndpoints]: auth header, device header, JSON in and
/// out, every failure turned into an [ApiException], and every call printed
/// by [ApiLogger] when [AppConfig.logNetwork] is on.
class ApiClient {
  ApiClient({
    required this._secureStore,
    required this._deviceIds,
    Dio? dio,
  })  : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              headers: {'Accept': 'application/json'},
            )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: _attachHeaders, onError: _onError));
    // After the headers interceptor, so the log shows what is really sent.
    if (AppConfig.logNetwork) _dio.interceptors.add(ApiLogger());
  }

  final Dio _dio;
  final SecureStore _secureStore;
  final DeviceIdService _deviceIds;

  SessionExpiredHandler? onSessionExpired;

  Future<void> _attachHeaders(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _secureStore.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['X-Device-Id'] = await _deviceIds.id();
    handler.next(options);
  }

  void _onError(DioException e, ErrorInterceptorHandler handler) {
    final status = e.response?.statusCode;
    final isPublic = ApiEndpoints.public.contains(e.requestOptions.path);
    final apiError = ApiException.fromDio(e);

    if (!isPublic && (status == 401 || (status == 403 && apiError.code == 'ACCOUNT_BLOCKED'))) {
      unawaited(onSessionExpired?.call(apiError));
    }
    handler.next(e);
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: query));

  Future<Map<String, dynamic>> post(String path, {Object? body}) =>
      _send(() => _dio.post<Object?>(path, data: body ?? const <String, dynamic>{}));

  /// Downloads raw bytes from an authenticated endpoint (lecture PDFs).
  Future<Uint8List> download(
    String path, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(minutes: 5)),
        onReceiveProgress: onProgress,
        cancelToken: cancelToken,
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
      return {'data': data};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
