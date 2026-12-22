import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../models/team_models.dart';

class TeamRepository {
  final ApiClient _api;
  TeamRepository(this._api);

  Future<PageResult<TeamCardModel>> listTeams({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/teams', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamCardModel.fromJson);
  }

  Future<PageResult<TeamCardModel>> searchTeams(String keyword, {int page = 1, int pageSize = 20}) async {
    final data = await _api.get(
      '/api/teams/search',
      queryParameters: {'keyword': keyword.trim(), 'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamCardModel.fromJson);
  }

  Future<PageResult<TeamCardModel>> listMyTeams({
    required String role, // created | joined
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _api.get(
      '/api/teams/mine',
      queryParameters: {'role': role, 'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamCardModel.fromJson);
  }

  Future<TeamDetailModel> getDetail(int id) async {
    final data = await _api.get('/api/teams/$id');
    return TeamDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TeamDetailModel> createTeam({
    required String title,
    String? description,
    String? coverUrl,
    String? eventTime,
    String? location,
    required String visibility,
    required String joinType,
    String? joinQuestion,
    String? password,
    int? maxMembers,
  }) async {
    final data = await _api.post(
      '/api/teams',
      data: {
        'title': title.trim(),
        'description': _nullIfBlank(description),
        'coverUrl': _nullIfBlank(coverUrl),
        'eventTime': ?eventTime,
        'location': _nullIfBlank(location),
        'visibility': visibility,
        'joinType': joinType,
        'joinQuestion': _nullIfBlank(joinQuestion),
        'password': _nullIfBlank(password),
        'maxMembers': ?maxMembers,
      },
    );
    return TeamDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TeamDetailModel> updateTeam(
    int id, {
    required String title,
    String? description,
    String? coverUrl,
    String? eventTime,
    String? location,
    required String visibility,
    required String joinType,
    String? joinQuestion,
    String? password,
    int? maxMembers,
  }) async {
    final data = await _api.put(
      '/api/teams/$id',
      data: {
        'title': title.trim(),
        'description': _nullIfBlank(description),
        'coverUrl': _nullIfBlank(coverUrl),
        'eventTime': ?eventTime,
        'location': _nullIfBlank(location),
        'visibility': visibility,
        'joinType': joinType,
        'joinQuestion': _nullIfBlank(joinQuestion),
        'password': _nullIfBlank(password),
        'maxMembers': ?maxMembers,
      },
    );
    return TeamDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TeamDetailModel> updateAnnouncement(int id, String announcement) async {
    final data = await _api.put(
      '/api/teams/$id/announcement',
      data: {'announcement': announcement.trim()},
    );
    return TeamDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TeamDetailModel> joinTeam(int id, {String? password}) async {
    final data = await _api.post(
      '/api/teams/$id/join',
      data: {if (password != null && password.isNotEmpty) 'password': password},
    );
    return TeamDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<TeamJoinRequestModel> createJoinRequest(int teamId, String answer) async {
    final data = await _api.post(
      '/api/teams/$teamId/join-requests',
      data: {'answer': answer.trim()},
    );
    return TeamJoinRequestModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> cancelJoinRequest(int teamId, int reqId) async {
    await _api.delete('/api/teams/$teamId/join-requests/$reqId');
  }

  Future<PageResult<TeamJoinRequestModel>> listJoinRequests(
    int teamId, {
    String status = 'PENDING',
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _api.get(
      '/api/teams/$teamId/join-requests',
      queryParameters: {'status': status, 'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamJoinRequestModel.fromJson);
  }

  Future<void> approveJoinRequest(int teamId, int reqId) async {
    await _api.post('/api/teams/$teamId/join-requests/$reqId/approve');
  }

  Future<void> rejectJoinRequest(int teamId, int reqId) async {
    await _api.post('/api/teams/$teamId/join-requests/$reqId/reject');
  }

  Future<void> removeMember(int teamId, int userId) async {
    await _api.delete('/api/teams/$teamId/members/$userId');
  }

  Future<void> leaveTeam(int teamId) async {
    await _api.delete('/api/teams/$teamId/members/me');
  }

  Future<void> dissolveTeam(int teamId) async {
    await _api.post('/api/teams/$teamId/dissolve');
  }

  Future<({bool liked, int likeCount})> likeTeam(int id) async {
    final data = await _api.post('/api/teams/$id/like') as Map;
    return (liked: data['liked'] == true, likeCount: (data['likeCount'] as num?)?.toInt() ?? 0);
  }

  Future<({bool liked, int likeCount})> unlikeTeam(int id) async {
    final data = await _api.delete('/api/teams/$id/like') as Map;
    return (liked: data['liked'] == true, likeCount: (data['likeCount'] as num?)?.toInt() ?? 0);
  }

  Future<({bool favorited, int favoriteCount})> favoriteTeam(int id) async {
    final data = await _api.post('/api/teams/$id/favorite') as Map;
    return (
      favorited: data['favorited'] == true,
      favoriteCount: (data['favoriteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<({bool favorited, int favoriteCount})> unfavoriteTeam(int id) async {
    final data = await _api.delete('/api/teams/$id/favorite') as Map;
    return (
      favorited: data['favorited'] == true,
      favoriteCount: (data['favoriteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<PageResult<TeamCardModel>> listLikedTeams({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/me/liked/teams', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamCardModel.fromJson);
  }

  Future<PageResult<TeamCardModel>> listFavoritedTeams({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/me/favorites/teams', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), TeamCardModel.fromJson);
  }

  static String? _nullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
