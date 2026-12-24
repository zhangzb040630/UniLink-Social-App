import '../../../core/utils/format_utils.dart';
import '../../user/models/user_models.dart';

class TeamSummaryModel {
  final int id;
  final String title;
  final String? coverUrl;
  final bool dissolved;

  const TeamSummaryModel({
    required this.id,
    required this.title,
    this.coverUrl,
    this.dissolved = false,
  });

  factory TeamSummaryModel.fromJson(Map<String, dynamic> json) {
    return TeamSummaryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '队伍群聊',
      coverUrl: json['coverUrl']?.toString(),
      dissolved: json['dissolved'] == true,
    );
  }
}

class ChatMessageModel {
  final int id;
  final int conversationId;
  final int senderId;
  final String type; // TEXT | IMAGE
  final String content;
  final String? clientMsgId;
  final DateTime? createdAt;
  final bool pending;
  final bool failed;
  final String? failReason;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.content,
    this.clientMsgId,
    this.createdAt,
    this.pending = false,
    this.failed = false,
    this.failReason,
  });

  bool get isImage => type.toUpperCase() == 'IMAGE';

  String get previewText => isImage ? '[图片]' : content;

  ChatMessageModel copyWith({
    int? id,
    int? conversationId,
    int? senderId,
    String? type,
    String? content,
    String? clientMsgId,
    DateTime? createdAt,
    bool? pending,
    bool? failed,
    String? failReason,
    bool clearFailReason = false,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      type: type ?? this.type,
      content: content ?? this.content,
      clientMsgId: clientMsgId ?? this.clientMsgId,
      createdAt: createdAt ?? this.createdAt,
      pending: pending ?? this.pending,
      failed: failed ?? this.failed,
      failReason: clearFailReason ? null : (failReason ?? this.failReason),
    );
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      conversationId: (json['conversationId'] as num?)?.toInt() ?? 0,
      senderId: (json['senderId'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString().toUpperCase() ?? 'TEXT',
      content: json['content']?.toString() ?? '',
      clientMsgId: json['clientMsgId']?.toString(),
      createdAt: parseUtcDateTime(json['createdAt']),
    );
  }
}

class ConversationItemModel {
  final int id;
  final String type; // PRIVATE | TEAM
  final UserCardModel? peerUser;
  final TeamSummaryModel? team;
  final ChatMessageModel? lastMessage;
  final int unread;
  final bool? isFriend;
  final int? strangerRemaining;
  final bool teamDissolved;
  final DateTime? updatedAt;

  const ConversationItemModel({
    required this.id,
    required this.type,
    this.peerUser,
    this.team,
    this.lastMessage,
    this.unread = 0,
    this.isFriend,
    this.strangerRemaining,
    this.teamDissolved = false,
    this.updatedAt,
  });

  bool get isPrivate => type.toUpperCase() == 'PRIVATE';
  bool get isTeam => type.toUpperCase() == 'TEAM';

  String get displayName {
    if (isPrivate) {
      return peerUser?.nickname ?? '未知用户';
    }
    return team?.title ?? '队伍群聊';
  }

  String get previewText {
    if (lastMessage != null) {
      return lastMessage!.previewText;
    }
    if (isTeam && teamDissolved) {
      return '群聊已解散，记录只读。';
    }
    return isPrivate ? '打个招呼吧' : '进入群聊看看';
  }

  ConversationItemModel copyWith({
    ChatMessageModel? lastMessage,
    int? unread,
    bool? isFriend,
    int? strangerRemaining,
    bool clearStrangerRemaining = false,
    bool? teamDissolved,
    DateTime? updatedAt,
  }) {
    return ConversationItemModel(
      id: id,
      type: type,
      peerUser: peerUser,
      team: team,
      lastMessage: lastMessage ?? this.lastMessage,
      unread: unread ?? this.unread,
      isFriend: isFriend ?? this.isFriend,
      strangerRemaining:
          clearStrangerRemaining ? null : (strangerRemaining ?? this.strangerRemaining),
      teamDissolved: teamDissolved ?? this.teamDissolved,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ConversationItemModel.fromJson(Map<String, dynamic> json) {
    return ConversationItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString().toUpperCase() ?? 'PRIVATE',
      peerUser: json['peerUser'] is Map
          ? UserCardModel.fromJson(Map<String, dynamic>.from(json['peerUser'] as Map))
          : null,
      team: json['team'] is Map
          ? TeamSummaryModel.fromJson(Map<String, dynamic>.from(json['team'] as Map))
          : null,
      lastMessage: json['lastMessage'] is Map
          ? ChatMessageModel.fromJson(Map<String, dynamic>.from(json['lastMessage'] as Map))
          : null,
      unread: (json['unread'] as num?)?.toInt() ?? 0,
      isFriend: json['isFriend'] is bool ? json['isFriend'] as bool : null,
      strangerRemaining: (json['strangerRemaining'] as num?)?.toInt(),
      teamDissolved: json['teamDissolved'] == true,
      updatedAt: parseUtcDateTime(json['updatedAt']),
    );
  }
}
