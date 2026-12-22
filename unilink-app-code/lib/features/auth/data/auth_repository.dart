import '../../../core/network/api_client.dart';
import '../models/auth_models.dart';

class AuthRepository {
  final ApiClient _api;
  AuthRepository(this._api);

  Future<AuthResult> register({
    required String username,
    required String password,
    required String phone,
    String? email,
  }) async {
    final mail = email?.trim();
    final data = await _api.post(
      '/api/auth/register',
      data: {
        'username': username.trim(),
        'password': password,
        'phone': phone.trim(),
        if (mail != null && mail.isNotEmpty) 'email': mail,
      },
      notifyUnauthorized: false,
    );
    return AuthResult.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<AuthResult> login({
    required String username,
    required String password,
  }) async {
    final data = await _api.post(
      '/api/auth/login',
      data: {
        'username': username.trim(),
        'password': password,
      },
      notifyUnauthorized: false,
    );
    return AuthResult.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> logout() async {
    await _api.post('/api/auth/logout', notifyUnauthorized: false);
  }

  Future<MeUser> me({bool notifyUnauthorized = true}) async {
    final data = await _api.get('/api/auth/me', notifyUnauthorized: notifyUnauthorized);
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<TagModel>> listTags({String? keyword}) async {
    final data = await _api.get(
      '/api/tags',
      queryParameters: {
        if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
      },
    );
    final raw = (data as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => TagModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<TagModel> createCustomTag(String name) async {
    final data = await _api.post('/api/tags/custom', data: {'name': name.trim()});
    return TagModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MeUser> completeOnboarding({
    required List<int> tagIds,
    required List<String> customTags,
    required String currentStatus,
  }) async {
    final data = await _api.put(
      '/api/users/me/onboarding',
      data: {
        'tagIds': tagIds,
        'customTags': customTags,
        'currentStatus': currentStatus.trim(),
      },
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
