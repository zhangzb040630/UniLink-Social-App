import '../../../core/utils/format_utils.dart';
import '../../user/models/user_models.dart';

class NotificationItemModel {
  final int id;
  final String type;
  final UserCardModel? actor;
  final String? targetType;
  final int? targetId;
  final String content;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationItemModel({
    required this.id,
    required this.type,
    this.actor,
    this.targetType,
    this.targetId,
    required this.content,
    required this.isRead,
    this.createdAt,
  });

  NotificationItemModel copyWith({bool? isRead}) {
    return NotificationItemModel(
      id: id,
      type: type,
      actor: actor,
      targetType: targetType,
      targetId: targetId,
      content: content,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  String get iconName => switch (type) {
        'FRIEND_REQUEST' || 'FRIEND_ACCEPTED' || 'FRIEND_REJECTED' => 'user-plus-outline',
        'TEAM_APPLY' ||
        'TEAM_APPROVED' ||
        'TEAM_REJECTED' ||
        'TEAM_REMOVED' ||
        'TEAM_DISSOLVED' =>
          'users-outline',
        'POST_LIKE' || 'TEAM_LIKE' => 'thumb-up-outline',
        'POST_FAVORITE' || 'TEAM_FAVORITE' => 'bookmark-outline',
        'POST_COMMENT' || 'POST_REPLY' => 'message-outline',
        _ => 'bell-outline',
      };

  String get iconTone => switch (type) {
        'FRIEND_REQUEST' || 'FRIEND_ACCEPTED' => 'sage',
        'FRIEND_REJECTED' || 'TEAM_REJECTED' || 'TEAM_REMOVED' || 'TEAM_DISSOLVED' => 'coral',
        'TEAM_APPLY' || 'TEAM_APPROVED' => 'primary',
        'POST_LIKE' || 'TEAM_LIKE' || 'POST_FAVORITE' || 'TEAM_FAVORITE' => 'sun',
        'POST_COMMENT' || 'POST_REPLY' => 'coral',
        _ => 'sage',
      };

  String get categoryLabel => switch (type) {
        'FRIEND_REQUEST' || 'FRIEND_ACCEPTED' || 'FRIEND_REJECTED' => '好友',
        'TEAM_APPLY' ||
        'TEAM_APPROVED' ||
        'TEAM_REJECTED' ||
        'TEAM_REMOVED' ||
        'TEAM_DISSOLVED' ||
        'TEAM_LIKE' ||
        'TEAM_FAVORITE' =>
          '队伍',
        'POST_LIKE' || 'POST_COMMENT' || 'POST_REPLY' || 'POST_FAVORITE' => '动态',
        _ => '系统',
      };

  /// 是否应触发刷新会话列表（例如成为好友或队伍解散）
  bool get affectsConversationMeta =>
      type == 'FRIEND_ACCEPTED' ||
      type == 'TEAM_APPROVED' ||
      type == 'TEAM_REMOVED' ||
      type == 'TEAM_DISSOLVED';

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString().toUpperCase() ?? '',
      actor: json['actor'] is Map
          ? UserCardModel.fromJson(Map<String, dynamic>.from(json['actor'] as Map))
          : null,
      targetType: json['targetType']?.toString().toUpperCase(),
      targetId: (json['targetId'] as num?)?.toInt(),
      content: json['content']?.toString() ?? '',
      isRead: json['isRead'] == true,
      createdAt: parseUtcDateTime(json['createdAt']),
    );
  }
}
