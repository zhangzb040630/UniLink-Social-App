import '../../../core/utils/format_utils.dart';
import '../../user/models/user_models.dart';

class TeamCardModel {
  final int id;
  final String title;
  final String? coverUrl;
  final UserCardModel leader;
  final int memberCount;
  final int? maxMembers;
  final DateTime? eventTime;
  final String? location;
  final String visibility;
  final String joinType;
  final bool ended;
  final int likeCount;
  final int favoriteCount;
  final bool liked;
  final bool favorited;
  final String myRole; // LEADER | MEMBER | PENDING | NONE
  final DateTime? likedAt;
  final DateTime? favoritedAt;

  const TeamCardModel({
    required this.id,
    required this.title,
    this.coverUrl,
    required this.leader,
    required this.memberCount,
    this.maxMembers,
    this.eventTime,
    this.location,
    required this.visibility,
    required this.joinType,
    required this.ended,
    required this.likeCount,
    required this.favoriteCount,
    required this.liked,
    required this.favorited,
    required this.myRole,
    this.likedAt,
    this.favoritedAt,
  });

  bool get isFull => maxMembers != null && memberCount >= maxMembers!;
  bool get isMember => myRole == 'LEADER' || myRole == 'MEMBER';

  String get joinTypeLabel => switch (joinType) {
        'OPEN' => '自由加入',
        'APPROVAL' => '答个小题',
        'PASSWORD' => '口令加入',
        _ => joinType,
      };

  String get metaSummary {
    final parts = <String>[];
    if (eventTime != null) parts.add(formatShortDateTime(eventTime));
    if (location != null && location!.trim().isNotEmpty) parts.add(location!.trim());
    parts.add('${leader.nickname}带队');
    return parts.join(' · ');
  }

  String get kindForThumb {
    const kinds = ['walk', 'run', 'market'];
    return kinds[id.abs() % kinds.length];
  }

  factory TeamCardModel.fromJson(Map<String, dynamic> json) {
    return TeamCardModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      coverUrl: json['coverUrl']?.toString(),
      leader: UserCardModel.fromJson(Map<String, dynamic>.from(json['leader'] as Map)),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      maxMembers: (json['maxMembers'] as num?)?.toInt(),
      eventTime: parseUtcDateTime(json['eventTime']),
      location: json['location']?.toString(),
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      joinType: json['joinType']?.toString() ?? 'OPEN',
      ended: json['ended'] == true,
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      liked: json['liked'] == true,
      favorited: json['favorited'] == true,
      myRole: json['myRole']?.toString() ?? 'NONE',
      likedAt: parseUtcDateTime(json['likedAt']),
      favoritedAt: parseUtcDateTime(json['favoritedAt']),
    );
  }
}

class TeamMemberModel {
  final UserCardModel user;
  final String role; // LEADER | MEMBER
  final DateTime? joinedAt;

  const TeamMemberModel({
    required this.user,
    required this.role,
    this.joinedAt,
  });

  factory TeamMemberModel.fromJson(Map<String, dynamic> json) {
    return TeamMemberModel(
      user: UserCardModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      role: json['role']?.toString() ?? 'MEMBER',
      joinedAt: parseUtcDateTime(json['joinedAt']),
    );
  }
}

class TeamDetailModel {
  final int id;
  final String title;
  final String? description;
  final String? coverUrl;
  final UserCardModel leader;
  final int memberCount;
  final int? maxMembers;
  final DateTime? eventTime;
  final String? location;
  final String visibility;
  final String joinType;
  final String? joinQuestion;
  final String? announcement;
  final bool ended;
  final bool dissolved;
  final int likeCount;
  final int favoriteCount;
  final bool liked;
  final bool favorited;
  final String myRole; // LEADER | MEMBER | PENDING | NONE
  final int? myPendingRequestId;
  final int? pendingRequestCount;
  final int? conversationId;
  final List<TeamMemberModel> members;
  final DateTime? createdAt;

  const TeamDetailModel({
    required this.id,
    required this.title,
    this.description,
    this.coverUrl,
    required this.leader,
    required this.memberCount,
    this.maxMembers,
    this.eventTime,
    this.location,
    required this.visibility,
    required this.joinType,
    this.joinQuestion,
    this.announcement,
    required this.ended,
    required this.dissolved,
    required this.likeCount,
    required this.favoriteCount,
    required this.liked,
    required this.favorited,
    required this.myRole,
    this.myPendingRequestId,
    this.pendingRequestCount,
    this.conversationId,
    required this.members,
    this.createdAt,
  });

  bool get isLeader => myRole == 'LEADER';
  bool get isMember => myRole == 'LEADER' || myRole == 'MEMBER';
  bool get isPending => myRole == 'PENDING';
  bool get isFull => maxMembers != null && memberCount >= maxMembers!;

  String get joinTypeLabel => switch (joinType) {
        'OPEN' => '自由加入',
        'APPROVAL' => '答个小题',
        'PASSWORD' => '口令加入',
        _ => joinType,
      };

  factory TeamDetailModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = (json['members'] as List?) ?? const [];
    return TeamDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      coverUrl: json['coverUrl']?.toString(),
      leader: UserCardModel.fromJson(Map<String, dynamic>.from(json['leader'] as Map)),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      maxMembers: (json['maxMembers'] as num?)?.toInt(),
      eventTime: parseUtcDateTime(json['eventTime']),
      location: json['location']?.toString(),
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      joinType: json['joinType']?.toString() ?? 'OPEN',
      joinQuestion: json['joinQuestion']?.toString(),
      announcement: json['announcement']?.toString(),
      ended: json['ended'] == true,
      dissolved: json['dissolved'] == true,
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      liked: json['liked'] == true,
      favorited: json['favorited'] == true,
      myRole: json['myRole']?.toString() ?? 'NONE',
      myPendingRequestId: (json['myPendingRequestId'] as num?)?.toInt(),
      pendingRequestCount: (json['pendingRequestCount'] as num?)?.toInt(),
      conversationId: (json['conversationId'] as num?)?.toInt(),
      members: rawMembers
          .whereType<Map>()
          .map((e) => TeamMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: parseUtcDateTime(json['createdAt']),
    );
  }
}

class TeamJoinRequestModel {
  final int id;
  final int teamId;
  final UserCardModel applicant;
  final String? answer;
  final String status; // PENDING | APPROVED | REJECTED | CANCELLED
  final DateTime? createdAt;
  final DateTime? handledAt;

  const TeamJoinRequestModel({
    required this.id,
    required this.teamId,
    required this.applicant,
    this.answer,
    required this.status,
    this.createdAt,
    this.handledAt,
  });

  factory TeamJoinRequestModel.fromJson(Map<String, dynamic> json) {
    return TeamJoinRequestModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      teamId: (json['teamId'] as num?)?.toInt() ?? 0,
      applicant: UserCardModel.fromJson(Map<String, dynamic>.from(json['applicant'] as Map)),
      answer: json['answer']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      createdAt: parseUtcDateTime(json['createdAt']),
      handledAt: parseUtcDateTime(json['handledAt']),
    );
  }
}
