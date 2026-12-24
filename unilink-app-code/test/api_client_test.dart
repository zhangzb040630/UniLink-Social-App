import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_app/core/network/api_client.dart';
import 'package:design_app/core/network/api_exception.dart';
import 'package:design_app/core/storage/token_storage.dart';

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
  test('unwraps successful response and attaches Bearer token', () async {
    String? sentAuth;
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((options) async {
      sentAuth = options.headers['Authorization']?.toString();
      return _jsonBody({
        'code': 0,
        'message': 'ok',
        'data': {'hello': 'world'},
      });
    });

    final storage = MemoryTokenStorage('jwt-abc');
    final client = ApiClient(dio: dio, tokenStorage: storage);
    final data = await client.get('/api/auth/me') as Map<String, dynamic>;

    expect(sentAuth, 'Bearer jwt-abc');
    expect(data['hello'], 'world');
  });

  test('throws ApiException on non-zero business code', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((_) async {
      return _jsonBody({
        'code': 10005,
        'message': '登录失败次数过多，请 10 分钟后再试',
        'data': null,
      }, status: 429);
    });

    final client = ApiClient(dio: dio, tokenStorage: MemoryTokenStorage());
    await expectLater(
      () => client.post('/api/auth/login', data: {'username': 'a', 'password': 'b'}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 10005)
            .having((e) => e.message, 'message', contains('登录失败次数过多')),
      ),
    );
  });

  test('clears token and invokes onUnauthorized on 401', () async {
    var called = false;
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((_) async {
      return _jsonBody({
        'code': 40100,
        'message': '未登录或登录已过期',
        'data': null,
      }, status: 401);
    });

    final storage = MemoryTokenStorage('expired-token');
    final client = ApiClient(
      dio: dio,
      tokenStorage: storage,
      onUnauthorized: () async {
        called = true;
      },
    );

    await expectLater(() => client.get('/api/users/me'), throwsA(isA<ApiException>()));
    expect(called, isTrue);
    expect(await storage.readToken(), isNull);
  });

  test('uploadFile detects PNG magic bytes and sets image/png contentType', () async {
    String? sentMime;
    String? sentFilename;
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    dio.httpClientAdapter = _MockAdapter((options) async {
      final form = options.data as FormData;
      final file = form.files.first.value;
      sentMime = file.contentType?.mimeType;
      sentFilename = file.filename;
      return _jsonBody({
        'code': 0,
        'message': 'ok',
        'data': {'url': '/uploads/post/demo.png'},
      });
    });

    const pngHeader = <int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D,
    ];
    final client = ApiClient(dio: dio, tokenStorage: MemoryTokenStorage('jwt-up'));
    final data = await client.uploadFile(
      '/api/files/upload',
      bytes: pngHeader,
      filename: 'photo.jpg',
      queryParameters: {'scene': 'post'},
    ) as Map<String, dynamic>;

    expect(sentMime, 'image/png');
    expect(sentFilename, 'photo.png');
    expect(data['url'], '/uploads/post/demo.png');
  });
}
