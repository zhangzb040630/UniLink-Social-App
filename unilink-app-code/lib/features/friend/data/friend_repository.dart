import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../user/models/user_models.dart';
import '../models/friend_models.dart';

class FriendRepository {
  final ApiClient _api;
  FriendRepository(this._api);

  Future<List<UserCardModel>> listFriends() async {
    final data = await _api.get('/api/friends');
    final raw = (data as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => UserCardModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> deleteFriend(int userId) async {
    await _api.delete('/api/friends/$userId');
  }

  Future<FriendRequestModel> sendRequest(int toUserId, {String? message}) async {
    final msg = message?.trim();
    final data = await _api.post(
      '/api/friends/requests',
      data: {
        'toUserId': toUserId,
        if (msg != null && msg.isNotEmpty) 'message': msg,
      },
    );
    return FriendRequestModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PageResult<FriendRequestModel>> listRequests({
    required String type, // received | sent
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _api.get(
      '/api/friends/requests',
      queryParameters: {
        'type': type,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      FriendRequestModel.fromJson,
    );
  }

  Future<void> acceptRequest(int id) async {
    await _api.post('/api/friends/requests/$id/accept');
  }

  Future<void> rejectRequest(int id) async {
    await _api.post('/api/friends/requests/$id/reject');
  }

  Future<void> cancelRequest(int id) async {
    await _api.post('/api/friends/requests/$id/cancel');
  }

  Future<List<BlockItemModel>> listBlocks() async {
    final data = await _api.get('/api/blocks');
    final raw = (data as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => BlockItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> blockUser(int userId) async {
    await _api.post('/api/blocks/$userId');
  }

  Future<void> unblockUser(int userId) async {
    await _api.delete('/api/blocks/$userId');
  }

  Future<void> submitReport({
    required String targetType,
    required int targetId,
    required String reason,
    String? description,
  }) async {
    final desc = description?.trim();
    await _api.post(
      '/api/reports',
      data: {
        'targetType': targetType,
        'targetId': targetId,
        'reason': reason,
        if (desc != null && desc.isNotEmpty) 'description': desc,
      },
    );
  }
}
