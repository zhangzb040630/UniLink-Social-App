import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../models/notification_models.dart';

class NotificationRepository {
  final ApiClient _api;

  NotificationRepository(this._api);

  Future<PageResult<NotificationItemModel>> list({
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _api.get(
      '/api/notifications',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      NotificationItemModel.fromJson,
    );
  }

  Future<int> unreadCount() async {
    final data = await _api.get('/api/notifications/unread-count');
    if (data is Map && data['count'] != null) {
      return (data['count'] as num).toInt();
    }
    return 0;
  }

  Future<void> markRead(int id) async {
    await _api.post('/api/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.post('/api/notifications/read-all');
  }
}
