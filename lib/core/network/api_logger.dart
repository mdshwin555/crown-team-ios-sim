import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Prints every API call to the console as one readable block per step:
///
///   ┌── → POST http://127.0.0.1:8010/api/login  #3
///   │ Headers: Accept: application/json · X-Device-Id: android-…
///   │ Body:
///   │ { "phone": "+963…" }
///   └──
///   ┌── ← 200 POST http://127.0.0.1:8010/api/login  #3 · 182 ms · 1.2 KB
///   │ { "success": true, … }
///   └──
///
/// The `#n` ties a response to its request when calls overlap. Tokens and
/// passwords are masked, binary bodies (lecture PDFs) show only their size,
/// and long bodies are cut at [maxBodyChars]. Added by `ApiClient` only when
/// `AppConfig.logNetwork` is on (debug builds by default).
class ApiLogger extends Interceptor {
  ApiLogger({this.maxBodyChars = 4000, DebugPrintCallback? printer}) : _print = printer ?? debugPrint;

  final int maxBodyChars;
  final DebugPrintCallback _print;
  int _sequence = 0;

  static const _idKey = 'api_logger.id';
  static const _startKey = 'api_logger.start';
  static const _sensitiveKeys = {'token', 'access_token', 'refresh_token', 'password', 'authorization'};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final id = ++_sequence;
    options.extra[_idKey] = id;
    options.extra[_startKey] = DateTime.now();

    _block('→ ${options.method} ${options.uri}  #$id', [
      'Headers: ${_headers(options.headers)}',
      if (options.data != null) ...['Body:', ..._body(options.data)],
    ]);
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    final size = _size(response);
    _block(
      '← ${response.statusCode} ${options.method} ${options.uri}  #${options.extra[_idKey]} · ${_elapsed(options)}'
      '${size == null ? '' : ' · $size'}',
      _body(response.data, binary: options.responseType == ResponseType.bytes),
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final response = err.response;
    final what = response?.statusCode?.toString() ?? err.type.name;
    _block('✖ $what ${options.method} ${options.uri}  #${options.extra[_idKey]} · ${_elapsed(options)}', [
      if (response == null) err.message ?? err.error?.toString() ?? 'no response',
      if (response?.data != null) ..._body(response!.data, binary: options.responseType == ResponseType.bytes),
    ]);
    handler.next(err);
  }

  void _block(String title, List<String> lines) {
    final out = StringBuffer('┌── $title');
    for (final line in lines) {
      for (final part in line.split('\n')) {
        out.write('\n│ $part');
      }
    }
    out.write('\n└──');
    _print(out.toString());
  }

  String _headers(Map<String, dynamic> headers) =>
      headers.entries.map((h) => '${h.key}: ${_isSensitive(h.key) ? _mask(h.value.toString()) : h.value}').join(' · ');

  List<String> _body(Object? data, {bool binary = false}) {
    if (data == null) return const [];
    if (binary || data is List<int>) {
      return ['<binary ${_bytes(data is List ? data.length : 0)}>'];
    }
    if (data is FormData) {
      return [
        for (final field in data.fields) '${field.key}: ${_isSensitive(field.key) ? _mask(field.value) : field.value}',
        for (final file in data.files) '${file.key}: <file ${file.value.filename ?? ''} ${_bytes(file.value.length)}>',
      ];
    }

    Object? value = data;
    if (data is String) {
      try {
        value = jsonDecode(data);
      } on FormatException {
        return [_cut(data)];
      }
    }
    try {
      return [_cut(const JsonEncoder.withIndent('  ').convert(_redact(value)))];
    } on JsonUnsupportedObjectError {
      return [_cut(value.toString())];
    }
  }

  Object? _redact(Object? value) {
    if (value is Map) {
      return {
        for (final e in value.entries)
          e.key.toString():
              _isSensitive(e.key.toString()) && e.value != null ? _mask(e.value.toString()) : _redact(e.value),
      };
    }
    if (value is List) return value.map(_redact).toList();
    return value;
  }

  bool _isSensitive(String key) => _sensitiveKeys.contains(key.toLowerCase());

  /// Keeps enough to tell two tokens apart, never the whole secret.
  String _mask(String value) {
    final keep = math.min(8, value.length ~/ 3);
    return '${value.substring(0, keep)}…(${value.length} chars, masked)';
  }

  String _cut(String text) => text.length <= maxBodyChars
      ? text
      : '${text.substring(0, maxBodyChars)}\n… (+${text.length - maxBodyChars} chars)';

  String _elapsed(RequestOptions options) {
    final start = options.extra[_startKey];
    return start is DateTime ? '${DateTime.now().difference(start).inMilliseconds} ms' : '? ms';
  }

  String? _size(Response<dynamic> response) {
    final header = int.tryParse(response.headers.value(Headers.contentLengthHeader) ?? '');
    if (header != null) return _bytes(header);
    final data = response.data;
    if (data is List<int>) return _bytes(data.length);
    return null;
  }

  static String _bytes(int n) {
    if (n < 1024) return '$n B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
