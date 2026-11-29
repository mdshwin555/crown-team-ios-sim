import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/network/api_logger.dart';

/// Answers every request with a canned status and body, no network.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body, {this.contentType = 'application/json'});

  final int status;
  final List<int> body;
  final String contentType;

  @override
  Future<ResponseBody> fetch(
      RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromBytes(body, status, headers: {
      Headers.contentTypeHeader: [contentType],
      Headers.contentLengthHeader: ['${body.length}'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late List<String> printed;
  String all() => printed.join('\n');

  Dio dioAnswering(int status, Object body, {String contentType = 'application/json', int maxBodyChars = 4000}) {
    final bytes = body is List<int> ? body : utf8.encode(jsonEncode(body));
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8010/api'))
      ..httpClientAdapter = _FakeAdapter(status, bytes, contentType: contentType)
      ..interceptors.add(ApiLogger(maxBodyChars: maxBodyChars, printer: (m, {wrapWidth}) => printed.add(m ?? '')));
    return dio;
  }

  setUp(() => printed = []);

  test('prints the request and its response as two numbered blocks', () async {
    final dio = dioAnswering(200, {
      'success': true,
      'data': {'id': 1, 'name': 'طالب'},
    });

    await dio.post<Object?>('/verify-otp', data: {'phone': '+963900000001', 'otp': '12345'});

    expect(printed, hasLength(2));
    expect(printed[0], startsWith('┌── → POST http://127.0.0.1:8010/api/verify-otp  #1'));
    expect(printed[0], contains('"phone": "+963900000001"'));
    expect(printed[1], startsWith('┌── ← 200 POST http://127.0.0.1:8010/api/verify-otp  #1 · '));
    expect(printed[1], contains('"name": "طالب"'));
    expect(printed[1], endsWith('└──'));
  });

  test('masks the bearer token, returned tokens and passwords', () async {
    final dio = dioAnswering(200, {
      'data': {
        'token': '55|Abc123SecretSanctumTokenValue',
        'user': {'id': 1}
      },
    });

    await dio.post<Object?>(
      '/login',
      data: {'phone': '+963900000001', 'password': 'hunter2-long'},
      options: Options(headers: {'Authorization': 'Bearer 55|Abc123SecretSanctumTokenValue'}),
    );

    expect(all(), isNot(contains('Abc123SecretSanctumTokenValue')));
    expect(all(), isNot(contains('hunter2-long')));
    expect(all(), contains('masked'));
    expect(all(), contains('"id": 1'), reason: 'non-secret fields stay readable');
  });

  test('an error response is printed with its status and body', () async {
    final dio = dioAnswering(422, {'message': 'OTP is invalid or expired'});

    await expectLater(dio.post<Object?>('/verify-otp', data: {'otp': '1'}), throwsA(isA<DioException>()));

    expect(printed.last, startsWith('┌── ✖ 422 POST http://127.0.0.1:8010/api/verify-otp  #1'));
    expect(printed.last, contains('OTP is invalid or expired'));
  });

  test('binary bodies (lecture PDFs) show their size, not their bytes', () async {
    final pdf = List<int>.filled(2048, 37);
    final dio = dioAnswering(200, pdf, contentType: 'application/pdf');

    await dio.get<List<int>>('/lectures/110/file', options: Options(responseType: ResponseType.bytes));

    expect(printed.last, contains('<binary 2.0 KB>'));
    expect(printed.last, contains('· 2.0 KB'));
  });

  test('long bodies are cut so the console stays usable', () async {
    final dio = dioAnswering(200, {'data': 'x' * 500}, maxBodyChars: 100);

    await dio.get<Object?>('/subjects');

    expect(printed.last, contains('chars)'));
    expect(printed.last.length, lessThan(400));
  });
}
