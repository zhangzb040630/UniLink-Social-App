import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unilink_admin/api/admin_api.dart';
import 'package:unilink_admin/api/admin_api_exception.dart';

class _MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody _jsonBody(Map<String, dynamic> data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    },
  );
}

void main() {
  test('unwraps ok response and sends Bearer token', () async {
    String? sentAuth;
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((options) async {
      sentAuth = options.headers['Authorization']?.toString();
      return _jsonBody({
        'code': 0,
        'message': 'ok',
        'data': {
          'userCount': 10,
          'postCount': 20,
          'teamCount': 5,
          'pendingReportCount': 2,
        },
      });
    });

    final api = AdminApi(dio: dio, tokenProvider: () => 'tok-123');
    final overview = await api.getOverview();
    expect(sentAuth, 'Bearer tok-123');
    expect(overview.userCount, 10);
    expect(overview.postCount, 20);
    expect(overview.teamCount, 5);
    expect(overview.pendingReportCount, 2);
  });

  test('throws AdminApiException on non-zero business code', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((_) async {
      return _jsonBody({
        'code': 60003,
        'message': '不能封禁管理员账号',
        'data': null,
      }, status: 403);
    });

    final api = AdminApi(dio: dio);
    expect(
      () => api.banUser(1),
      throwsA(
        isA<AdminApiException>()
            .having((e) => e.code, 'code', 60003)
            .having((e) => e.message, 'message', '不能封禁管理员账号'),
      ),
    );
  });

  test('triggers onUnauthorized callback on HTTP 401', () async {
    var unauthorizedCalled = false;
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((_) async {
      return _jsonBody({
        'code': 40100,
        'message': '未登录或登录已过期',
        'data': null,
      }, status: 401);
    });

    final api = AdminApi(
      dio: dio,
      onUnauthorized: () => unauthorizedCalled = true,
    );
    await expectLater(() => api.getOverview(), throwsA(isA<AdminApiException>()));
    expect(unauthorizedCalled, isTrue);
  });
}
