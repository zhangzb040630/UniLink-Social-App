import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../models/chat_models.dart';

class ChatRepository {
  final ApiClient _api;

  ChatRepository(this._api);

  Future<PageResult<ConversationItemModel>> listConversations({
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _api.get(
      '/api/chat/conversations',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      ConversationItemModel.fromJson,
    );
  }

  Future<int> openPrivate(int peerUserId) async {
    final data = await _api.post('/api/chat/private/$peerUserId');
    if (data is Map && data['conversationId'] != null) {
      return (data['conversationId'] as num).toInt();
    }
    return 0;
  }

  Future<List<ChatMessageModel>> listMessages(
    int conversationId, {
    int? beforeId,
    int limit = 30,
  }) async {
    final data = await _api.get(
      '/api/chat/conversations/$conversationId/messages',
      queryParameters: {
        'beforeId': ?beforeId,
        'limit': limit,
      },
    );
    final raw = (data as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<ChatMessageModel> sendMessageHttp(
    int conversationId, {
    required String clientMsgId,
    required String type,
    required String content,
  }) async {
    final data = await _api.post(
      '/api/chat/conversations/$conversationId/messages',
      data: {
        'clientMsgId': clientMsgId,
        'type': type,
        'content': content,
      },
    );
    return ChatMessageModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> markRead(int conversationId, int lastReadMessageId) async {
    await _api.post(
      '/api/chat/conversations/$conversationId/read',
      data: {'lastReadMessageId': lastReadMessageId},
    );
  }
}
