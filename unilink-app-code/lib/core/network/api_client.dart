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
    final meta = _resolveImageUploadMeta(bytes, filename);
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: meta.filename,
        contentType: meta.mimeType == null ? null : DioMediaType.parse(meta.mimeType!),
      ),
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

  static ({String filename, String? mimeType}) _resolveImageUploadMeta(
    List<int> bytes,
    String rawFilename,
  ) {
    final cleaned = rawFilename.trim();
    final detected = _detectImageMagic(bytes) ?? _detectImageByExt(cleaned);
    if (detected == null) {
      return (filename: cleaned.isEmpty ? 'upload.bin' : cleaned, mimeType: null);
    }

    final (mime, canonicalExt, allowedExts) = detected;
    if (cleaned.isEmpty) {
      return (filename: 'upload.$canonicalExt', mimeType: mime);
    }
    final dot = cleaned.lastIndexOf('.');
    if (dot < 0 || dot == cleaned.length - 1) {
      return (filename: '$cleaned.$canonicalExt', mimeType: mime);
    }
    final stem = cleaned.substring(0, dot);
    final ext = cleaned.substring(dot + 1).toLowerCase();
    if (allowedExts.contains(ext)) {
      return (filename: cleaned, mimeType: mime);
    }
    return (filename: '${stem.isEmpty ? 'upload' : stem}.$canonicalExt', mimeType: mime);
  }

  static (String, String, Set<String>)? _detectImageMagic(List<int> b) {
    if (b.length >= 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47 &&
        b[4] == 0x0D &&
        b[5] == 0x0A &&
        b[6] == 0x1A &&
        b[7] == 0x0A) {
      return ('image/png', 'png', const {'png'});
    }
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return ('image/jpeg', 'jpg', const {'jpg', 'jpeg'});
    }
    if (b.length >= 6 &&
        b[0] == 0x47 && // G
        b[1] == 0x49 && // I
        b[2] == 0x46 && // F
        b[3] == 0x38 && // 8
        (b[4] == 0x37 || b[4] == 0x39) && // 7 | 9
        b[5] == 0x61) {
      return ('image/gif', 'gif', const {'gif'});
    }
    if (b.length >= 12 &&
        b[0] == 0x52 && // R
        b[1] == 0x49 && // I
        b[2] == 0x46 && // F
        b[3] == 0x46 && // F
        b[8] == 0x57 && // W
        b[9] == 0x45 && // E
        b[10] == 0x42 && // B
        b[11] == 0x50) {
      return ('image/webp', 'webp', const {'webp'});
    }
    return null;
  }

  static (String, String, Set<String>)? _detectImageByExt(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return null;
    final ext = filename.substring(dot + 1).toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => ('image/jpeg', 'jpg', const {'jpg', 'jpeg'}),
      'png' => ('image/png', 'png', const {'png'}),
      'webp' => ('image/webp', 'webp', const {'webp'}),
      'gif' => ('image/gif', 'gif', const {'gif'}),
      _ => null,
    };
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
