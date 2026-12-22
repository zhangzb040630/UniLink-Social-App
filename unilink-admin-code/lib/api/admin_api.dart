import 'package:dio/dio.dart';

import '../models/admin_models.dart';
import 'admin_api_exception.dart';
import 'admin_config.dart';

class AdminApi {
  final Dio _dio;
  final String? Function()? tokenProvider;
  final void Function()? onUnauthorized;

  AdminApi({
    Dio? dio,
    this.tokenProvider,
    this.onUnauthorized,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AdminConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                contentType: Headers.jsonContentType,
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = tokenProvider?.call();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  Future<dynamic> _request(
    Future<Response<dynamic>> Function() call, {
    bool notifyUnauthorized = true,
  }) async {
    try {
      final res = await call();
      return _unwrap(res.data, statusCode: res.statusCode, notifyUnauthorized: notifyUnauthorized);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      if (body is Map) {
        final code = (body['code'] as num?)?.toInt() ?? status ?? -1;
        final msg = body['message']?.toString().trim();
        final err = AdminApiException(
          code,
          (msg != null && msg.isNotEmpty) ? msg : '请求失败（$status）',
          statusCode: status,
        );
        if (err.isUnauthorized && notifyUnauthorized) {
          onUnauthorized?.call();
        }
        throw err;
      }
      if (status == 401) {
        if (notifyUnauthorized) onUnauthorized?.call();
        throw const AdminApiException(40100, '登录已过期，请重新登录', statusCode: 401);
      }
      throw AdminApiException(
        -1,
        '网络连接失败，请检查后端服务是否已启动',
        statusCode: status,
      );
    }
  }

  dynamic _unwrap(
    dynamic body, {
    int? statusCode,
    bool notifyUnauthorized = true,
  }) {
    if (body is! Map) {
      throw AdminApiException(-1, '响应格式异常', statusCode: statusCode);
    }
    final code = (body['code'] as num?)?.toInt() ?? -1;
    final message = body['message']?.toString() ?? '请求失败';
    if (code != 0) {
      final err = AdminApiException(code, message, statusCode: statusCode);
      if (err.isUnauthorized && notifyUnauthorized) {
        onUnauthorized?.call();
      }
      throw err;
    }
    return body['data'];
  }

  Future<(String token, AdminMe user)> login(String username, String password) async {
    final data = await _request(
      () => _dio.post('/api/auth/login', data: {'username': username, 'password': password}),
      notifyUnauthorized: false,
    );
    final map = Map<String, dynamic>.from(data as Map);
    final token = map['token']?.toString() ?? '';
    final user = AdminMe.fromJson(Map<String, dynamic>.from(map['user'] as Map));
    return (token, user);
  }

  Future<AdminMe> me({bool notifyUnauthorized = true}) async {
    final data = await _request(
      () => _dio.get('/api/auth/me'),
      notifyUnauthorized: notifyUnauthorized,
    );
    return AdminMe.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> logout() async {
    await _request(() => _dio.post('/api/auth/logout'), notifyUnauthorized: false);
  }

  Future<AdminOverview> getOverview() async {
    final data = await _request(() => _dio.get('/api/admin/overview'));
    return AdminOverview.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<AdminPageResult<AdminReportItem>> listReports({
    String? status,
    String? targetType,
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _request(
      () => _dio.get(
        '/api/admin/reports',
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
          if (targetType != null && targetType.isNotEmpty) 'targetType': targetType,
          'page': page,
          'pageSize': pageSize,
        },
      ),
    );
    return AdminPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminReportItem.fromJson,
    );
  }

  Future<void> handleReport(int id, String action) async {
    await _request(() => _dio.post('/api/admin/reports/$id/handle', data: {'action': action}));
  }

  Future<AdminPageResult<AdminUserItem>> listUsers({
    String? keyword,
    String? status,
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _request(
      () => _dio.get(
        '/api/admin/users',
        queryParameters: {
          if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          'page': page,
          'pageSize': pageSize,
        },
      ),
    );
    return AdminPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminUserItem.fromJson,
    );
  }

  Future<void> banUser(int id) async {
    await _request(() => _dio.post('/api/admin/users/$id/ban'));
  }

  Future<void> unbanUser(int id) async {
    await _request(() => _dio.post('/api/admin/users/$id/unban'));
  }

  Future<AdminPageResult<AdminPostItem>> listPosts({
    String? keyword,
    bool? deleted,
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _request(
      () => _dio.get(
        '/api/admin/posts',
        queryParameters: {
          if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
          'deleted': ?deleted,
          'page': page,
          'pageSize': pageSize,
        },
      ),
    );
    return AdminPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminPostItem.fromJson,
    );
  }

  Future<void> deletePost(int id) async {
    await _request(() => _dio.delete('/api/admin/posts/$id'));
  }

  Future<AdminPageResult<AdminTeamItem>> listTeams({
    String? keyword,
    String? status,
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _request(
      () => _dio.get(
        '/api/admin/teams',
        queryParameters: {
          if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
          if (status != null && status.isNotEmpty) 'status': status,
          'page': page,
          'pageSize': pageSize,
        },
      ),
    );
    return AdminPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminTeamItem.fromJson,
    );
  }

  Future<void> dissolveTeam(int id) async {
    await _request(() => _dio.post('/api/admin/teams/$id/dissolve'));
  }

  Future<AdminPageResult<AdminTagItem>> listTags({
    bool onlyCustom = true,
    String? keyword,
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _request(
      () => _dio.get(
        '/api/admin/tags',
        queryParameters: {
          'onlyCustom': onlyCustom,
          if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
          'page': page,
          'pageSize': pageSize,
        },
      ),
    );
    return AdminPageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminTagItem.fromJson,
    );
  }

  Future<void> deleteTag(int id) async {
    await _request(() => _dio.delete('/api/admin/tags/$id'));
  }
}
