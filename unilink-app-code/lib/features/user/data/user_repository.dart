import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../auth/models/auth_models.dart';
import '../models/user_models.dart';

class UserRepository {
  final ApiClient _api;
  UserRepository(this._api);

  Future<MeUser> getMe() async {
    final data = await _api.get('/api/users/me');
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MeUser> updateProfile({
    required String nickname,
    required String gender,
    String? birthday,
    String? school,
    String? majorOrJob,
    String? city,
    String? bio,
    String? currentStatus,
  }) async {
    final data = await _api.put(
      '/api/users/me/profile',
      data: {
        'nickname': nickname.trim(),
        'gender': gender,
        'birthday': (birthday != null && birthday.trim().isNotEmpty) ? birthday.trim() : null,
        'school': _nullIfBlank(school),
        'majorOrJob': _nullIfBlank(majorOrJob),
        'city': _nullIfBlank(city),
        'bio': _nullIfBlank(bio),
        'currentStatus': _nullIfBlank(currentStatus),
      },
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MeUser> updateTags({
    required List<int> tagIds,
    List<String> customTags = const [],
  }) async {
    final data = await _api.put(
      '/api/users/me/tags',
      data: {
        'tagIds': tagIds,
        'customTags': customTags,
      },
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _api.put(
      '/api/users/me/password',
      data: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<MeUser> updateEmail(String email) async {
    final data = await _api.put(
      '/api/users/me/email',
      data: {'email': email.trim()},
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MeUser> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _api.uploadFile(
      '/api/users/me/avatar',
      bytes: bytes,
      filename: filename,
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MeUser> uploadCover({
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _api.uploadFile(
      '/api/users/me/cover',
      bytes: bytes,
      filename: filename,
    );
    return MeUser.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<String> uploadImage({
    required String scene,
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await _api.uploadFile(
      '/api/files/upload',
      bytes: bytes,
      filename: filename,
      queryParameters: {'scene': scene},
    );
    if (data is Map) {
      return data['url']?.toString() ?? '';
    }
    return data?.toString() ?? '';
  }

  Future<PageResult<UserCardModel>> searchPlaza({
    List<int>? tagIds,
    String? gender,
    int? ageMin,
    int? ageMax,
    String? city,
    String? keyword,
    int page = 1,
    int pageSize = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      if (tagIds != null && tagIds.isNotEmpty) 'tagIds': tagIds.join(','),
      if (gender != null && gender.isNotEmpty) 'gender': gender,
      'ageMin': ?ageMin,
      'ageMax': ?ageMax,
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      if (keyword != null && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
    };
    final data = await _api.get('/api/plaza/profiles', queryParameters: params);
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      UserCardModel.fromJson,
    );
  }

  Future<UserHomeModel> getUserHome(int userId, {int page = 1}) async {
    final data = await _api.get('/api/users/$userId', queryParameters: {'page': page});
    return UserHomeModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PageResult<SearchUserItemModel>> searchUsers(
    String keyword, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _api.get(
      '/api/search/users',
      queryParameters: {
        'keyword': keyword.trim(),
        'page': page,
        'pageSize': pageSize,
      },
    );
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      SearchUserItemModel.fromJson,
    );
  }

  Future<List<SearchTagItemModel>> searchTags(String keyword) async {
    final data = await _api.get(
      '/api/search/tags',
      queryParameters: {'keyword': keyword.trim()},
    );
    final raw = (data as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => SearchTagItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PageResult<UserCardModel>> listUsersByTag(
    int tagId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _api.get(
      '/api/tags/$tagId/users',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      UserCardModel.fromJson,
    );
  }

  Future<RecommendResponseModel> getRecommendations({bool refresh = false}) async {
    final data = await _api.get(
      '/api/recommendations',
      queryParameters: {'refresh': refresh},
    );
    return RecommendResponseModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  static String? _nullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
