import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

class ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;
  final Future<void> Function()? onUnauthorized;

  ApiClient({
    Dio? dio,
    required TokenStorage tokenStorage,
    this.onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.normalizedBaseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                contentType: Headers.jsonContentType,
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static bool _shouldNotifyUnauthorized(String path) {
    return path != '/api/auth/login' && path != '/api/auth/register';
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool notifyUnauthorized = true,
  }) {
    return _request(
      path,
      () => _dio.get(path, queryParameters: queryParameters),
      notifyUnauthorized: notifyUnauthorized,
    );
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool notifyUnauthorized = true,
  }) {
    return _request(
      path,
      () => _dio.post(path, data: data, queryParameters: queryParameters),
      notifyUnauthorized: notifyUnauthorized,
    );
  }

  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool notifyUnauthorized = true,
  }) {
    return _request(
      path,
      () => _dio.put(path, data: data, queryParameters: queryParameters),
      notifyUnauthorized: notifyUnauthorized,
    );
  }

  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool notifyUnauthorized = true,
  }) {
    return _request(
      path,
      () => _dio.delete(path, data: data, queryParameters: queryParameters),
      notifyUnauthorized: notifyUnauthorized,
    );
  }

  Future<dynamic> uploadFile(
    String path, {
    required List<int> bytes,
    required String filename,
    Map<String, dynamic>? queryParameters,
  }) {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    return _request(
      path,
      () => _dio.post(
        path,
        data: formData,
        queryParameters: queryParameters,
        options: Options(contentType: Headers.multipartFormDataContentType),
      ),
    );
  }

  Future<dynamic> _request(
    String path,
    Future<Response<dynamic>> Function() call, {
    bool notifyUnauthorized = true,
  }) async {
    final allowNotify = notifyUnauthorized && _shouldNotifyUnauthorized(path);
    try {
      final res = await call();
      return await _unwrap(res.data, statusCode: res.statusCode, allowNotify: allowNotify);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      if (body is Map) {
        final code = (body['code'] as num?)?.toInt() ?? status ?? -1;
        final msg = body['message']?.toString().trim();
        final err = ApiException(
          code,
          (msg != null && msg.isNotEmpty) ? msg : '请求失败（$status）',
          statusCode: status,
        );
        if (err.isUnauthorized && allowNotify) {
          await _handleUnauthorized();
        }
        throw err;
      }
      if (status == 401) {
        if (allowNotify) await _handleUnauthorized();
        throw const ApiException(40100, '未登录或登录已过期', statusCode: 401);
      }
      throw ApiException(-1, '网络连接失败，请稍后重试', statusCode: status);
    }
  }

  Future<dynamic> _unwrap(
    dynamic body, {
    int? statusCode,
    required bool allowNotify,
  }) async {
    if (body is! Map) {
      throw ApiException(-1, '响应格式异常', statusCode: statusCode);
    }
    final code = (body['code'] as num?)?.toInt() ?? -1;
    final message = body['message']?.toString() ?? '请求失败';
    if (code != 0) {
      final err = ApiException(code, message, statusCode: statusCode);
      if (err.isUnauthorized && allowNotify) {
        await _handleUnauthorized();
      }
      throw err;
    }
    return body['data'];
  }

  Future<void> _handleUnauthorized() async {
    await _tokenStorage.clearToken();
    if (onUnauthorized != null) {
      await onUnauthorized!();
    }
  }
}
