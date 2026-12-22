DateTime? _parseUtcDateTime(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  if (s.isEmpty) return null;
  // 后端返回 UTC LocalDateTime（可能不带 Z），补上 Z 后再转本地时间展示。
  final hasZone = s.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(s);
  final normalized = hasZone ? s : '${s}Z';
  return DateTime.tryParse(normalized)?.toLocal();
}

String _two(int n) => n < 10 ? '0$n' : '$n';

String formatAdminTime(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} ${_two(local.hour)}:${_two(local.minute)}';
}

String formatAdminShortTime(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  return '${_two(local.month)}-${_two(local.day)} ${_two(local.hour)}:${_two(local.minute)}';
}

String formatAdminDate(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)}';
}

String avatarChar(String? name) {
  final s = (name ?? '').trim();
  if (s.isEmpty) return 'U';
  return s.substring(0, 1);
}

String avatarToneForId(int id) {
  const tones = ['sun', 'blue', 'sage', 'coral', 'teal'];
  return tones[id.abs() % tones.length];
}

class AdminPageResult<T> {
  final List<T> list;
  final int total;
  final int page;
  final int pageSize;

  const AdminPageResult({
    required this.list,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  factory AdminPageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemParser,
  ) {
    final rawList = (json['list'] as List?) ?? const [];
    return AdminPageResult<T>(
      list: rawList
          .whereType<Map>()
          .map((e) => itemParser(Map<String, dynamic>.from(e)))
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
    );
  }
}

class AdminMe {
  final int id;
  final String username;
  final String role;
  final String nickname;

  const AdminMe({
    required this.id,
    required this.username,
    required this.role,
    required this.nickname,
  });

  bool get isAdmin => role == 'ADMIN';

  factory AdminMe.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] is Map
        ? Map<String, dynamic>.from(json['profile'] as Map)
        : const <String, dynamic>{};
    final username = json['username']?.toString() ?? '';
    final nick = profile['nickname']?.toString().trim() ?? '';
    return AdminMe(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: username,
      role: json['role']?.toString() ?? '',
      nickname: nick.isNotEmpty ? nick : username,
    );
  }
}

class AdminOverview {
  final int userCount;
  final int postCount;
  final int teamCount;
  final int pendingReportCount;

  const AdminOverview({
    required this.userCount,
    required this.postCount,
    required this.teamCount,
    required this.pendingReportCount,
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    return AdminOverview(
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
      postCount: (json['postCount'] as num?)?.toInt() ?? 0,
      teamCount: (json['teamCount'] as num?)?.toInt() ?? 0,
      pendingReportCount: (json['pendingReportCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUserBrief {
  final int id;
  final String username;
  final String nickname;
  final String? avatarUrl;
  final String status;

  const AdminUserBrief({
    required this.id,
    required this.username,
    required this.nickname,
    required this.avatarUrl,
    required this.status,
  });

  factory AdminUserBrief.fromJson(Map<String, dynamic> json) {
    final username = json['username']?.toString() ?? '';
    final nick = json['nickname']?.toString().trim() ?? '';
    return AdminUserBrief(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: username,
      nickname: nick.isNotEmpty ? nick : username,
      avatarUrl: json['avatarUrl']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
    );
  }
}

class AdminReportItem {
  final int id;
  final String targetType;
  final int targetId;
  final String targetSummary;
  final bool targetClosed;
  final AdminUserBrief? targetAuthor;
  final AdminUserBrief? reporter;
  final String reason;
  final String? description;
  final String status;
  final int? handlerId;
  final String? handleAction;
  final DateTime? handledAt;
  final DateTime? createdAt;

  const AdminReportItem({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.targetSummary,
    required this.targetClosed,
    required this.targetAuthor,
    required this.reporter,
    required this.reason,
    required this.description,
    required this.status,
    required this.handlerId,
    required this.handleAction,
    required this.handledAt,
    required this.createdAt,
  });

  String get displayId => 'R-$id';

  String get typeLabel => switch (targetType) {
        'USER' => '用户',
        'POST' => '动态',
        'COMMENT' => '评论',
        'TEAM' => '队伍',
        _ => targetType,
      };

  String get typeMark => switch (targetType) {
        'USER' => '用',
        'POST' => '帖',
        'COMMENT' => '评',
        'TEAM' => '队',
        _ => '报',
      };

  String get typeTone => switch (targetType) {
        'USER' => 'primary',
        'POST' => 'coral',
        'COMMENT' => 'blue',
        'TEAM' => 'sage',
        _ => 'primary',
      };

  String get reasonLabel => switch (reason) {
        'SPAM' => '垃圾广告',
        'ADULT' => '色情低俗',
        'ABUSE' => '人身攻击',
        'FRAUD' => '诈骗虚假',
        'OTHER' => '其他情况',
        _ => reason,
      };

  String get statusLabel => switch (status) {
        'PENDING' => '待处理',
        'HANDLED' => '已处理',
        'DISMISSED' => '已驳回',
        _ => status,
      };

  String get actionLabel => switch (handleAction) {
        'DISMISS' => '驳回举报',
        'DELETE_CONTENT' => '删除内容',
        'BAN_USER' => '封禁用户',
        'DISSOLVE_TEAM' => '解散队伍',
        _ => handleAction ?? '—',
      };

  factory AdminReportItem.fromJson(Map<String, dynamic> json) {
    return AdminReportItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      targetType: json['targetType']?.toString() ?? '',
      targetId: (json['targetId'] as num?)?.toInt() ?? 0,
      targetSummary: json['targetSummary']?.toString() ?? '',
      targetClosed: json['targetClosed'] == true,
      targetAuthor: json['targetAuthor'] is Map
          ? AdminUserBrief.fromJson(Map<String, dynamic>.from(json['targetAuthor'] as Map))
          : null,
      reporter: json['reporter'] is Map
          ? AdminUserBrief.fromJson(Map<String, dynamic>.from(json['reporter'] as Map))
          : null,
      reason: json['reason']?.toString() ?? '',
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      handlerId: (json['handlerId'] as num?)?.toInt(),
      handleAction: json['handleAction']?.toString(),
      handledAt: _parseUtcDateTime(json['handledAt']),
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }
}

class AdminUserItem {
  final int id;
  final String username;
  final String nickname;
  final String? avatarUrl;
  final String? gender;
  final String? birthday;
  final int? age;
  final String? city;
  final String phone;
  final String? email;
  final String role;
  final String status;
  final bool onboardingDone;
  final DateTime? lastActiveAt;
  final DateTime? createdAt;

  const AdminUserItem({
    required this.id,
    required this.username,
    required this.nickname,
    required this.avatarUrl,
    required this.gender,
    required this.birthday,
    required this.age,
    required this.city,
    required this.phone,
    required this.email,
    required this.role,
    required this.status,
    required this.onboardingDone,
    required this.lastActiveAt,
    required this.createdAt,
  });

  String get displayId => 'U-$id';
  bool get isBanned => status == 'BANNED';

  String get genderLabel => switch (gender) {
        'MALE' => '男',
        'FEMALE' => '女',
        _ => '未知',
      };

  String get subtitle {
    final parts = <String>[username];
    if (gender == 'MALE' || gender == 'FEMALE') parts.add(genderLabel);
    if (age != null) parts.add('$age 岁');
    if (city != null && city!.trim().isNotEmpty) parts.add(city!.trim());
    return parts.join(' · ');
  }

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    final username = json['username']?.toString() ?? '';
    final nick = json['nickname']?.toString().trim() ?? '';
    return AdminUserItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: username,
      nickname: nick.isNotEmpty ? nick : username,
      avatarUrl: json['avatarUrl']?.toString(),
      gender: json['gender']?.toString(),
      birthday: json['birthday']?.toString(),
      age: (json['age'] as num?)?.toInt(),
      city: json['city']?.toString(),
      phone: json['phone']?.toString() ?? '—',
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? 'USER',
      status: json['status']?.toString() ?? 'ACTIVE',
      onboardingDone: json['onboardingDone'] == true,
      lastActiveAt: _parseUtcDateTime(json['lastActiveAt']),
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }
}

class AdminPostItem {
  final int id;
  final int authorId;
  final String? authorUsername;
  final String? authorNickname;
  final String? authorAvatarUrl;
  final String? authorStatus;
  final String content;
  final List<String> imageUrls;
  final String visibility;
  final int likeCount;
  final int commentCount;
  final int favoriteCount;
  final bool deleted;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  const AdminPostItem({
    required this.id,
    required this.authorId,
    required this.authorUsername,
    required this.authorNickname,
    required this.authorAvatarUrl,
    required this.authorStatus,
    required this.content,
    required this.imageUrls,
    required this.visibility,
    required this.likeCount,
    required this.commentCount,
    required this.favoriteCount,
    required this.deleted,
    required this.expiresAt,
    required this.createdAt,
  });

  String get displayId => 'P-$id';
  String get authorDisplay => (authorNickname != null && authorNickname!.trim().isNotEmpty)
      ? authorNickname!.trim()
      : (authorUsername ?? '用户 #$authorId');

  String get visibilityLabel => switch (visibility) {
        'PUBLIC' => '公开',
        'FRIENDS' => '仅好友',
        'PARTIAL' => '部分可见',
        'PRIVATE' => '私密',
        _ => visibility,
      };

  factory AdminPostItem.fromJson(Map<String, dynamic> json) {
    final imgs = (json['imageUrls'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    return AdminPostItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      authorId: (json['authorId'] as num?)?.toInt() ?? 0,
      authorUsername: json['authorUsername']?.toString(),
      authorNickname: json['authorNickname']?.toString(),
      authorAvatarUrl: json['authorAvatarUrl']?.toString(),
      authorStatus: json['authorStatus']?.toString(),
      content: json['content']?.toString() ?? '',
      imageUrls: imgs,
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      deleted: json['deleted'] == true,
      expiresAt: _parseUtcDateTime(json['expiresAt']),
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }
}

class AdminTeamItem {
  final int id;
  final String title;
  final String? description;
  final String? coverUrl;
  final int leaderId;
  final String? leaderUsername;
  final String? leaderNickname;
  final String visibility;
  final String joinType;
  final int memberCount;
  final int? maxMembers;
  final DateTime? eventTime;
  final String? location;
  final String status;
  final bool ended;
  final DateTime? createdAt;

  const AdminTeamItem({
    required this.id,
    required this.title,
    required this.description,
    required this.coverUrl,
    required this.leaderId,
    required this.leaderUsername,
    required this.leaderNickname,
    required this.visibility,
    required this.joinType,
    required this.memberCount,
    required this.maxMembers,
    required this.eventTime,
    required this.location,
    required this.status,
    required this.ended,
    required this.createdAt,
  });

  String get displayId => 'T-$id';
  bool get isDissolved => status == 'DISSOLVED';
  bool get isFull => maxMembers != null && memberCount >= maxMembers!;
  bool get canDissolve => !isDissolved;

  String get leaderDisplay => (leaderNickname != null && leaderNickname!.trim().isNotEmpty)
      ? leaderNickname!.trim()
      : (leaderUsername ?? '用户 #$leaderId');

  String get visibilityLabel => visibility == 'PRIVATE' ? '私密' : '公开';

  String get joinTypeLabel => switch (joinType) {
        'OPEN' => '自由加入',
        'APPROVAL' => '答题审核',
        'PASSWORD' => '密码加入',
        _ => joinType,
      };

  String get peopleLabel => maxMembers == null ? '$memberCount 人' : '$memberCount / $maxMembers';

  String get statusLabel {
    if (isDissolved) return '已解散';
    if (ended) return '已结束';
    if (isFull) return '已满员';
    return '招募中';
  }

  String get statusTone {
    if (isDissolved || ended) return 'neutral';
    if (isFull) return 'blue';
    return 'ok';
  }

  factory AdminTeamItem.fromJson(Map<String, dynamic> json) {
    return AdminTeamItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      coverUrl: json['coverUrl']?.toString(),
      leaderId: (json['leaderId'] as num?)?.toInt() ?? 0,
      leaderUsername: json['leaderUsername']?.toString(),
      leaderNickname: json['leaderNickname']?.toString(),
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      joinType: json['joinType']?.toString() ?? 'OPEN',
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
      maxMembers: (json['maxMembers'] as num?)?.toInt(),
      eventTime: _parseUtcDateTime(json['eventTime']),
      location: json['location']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      ended: json['ended'] == true,
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }
}

class AdminTagItem {
  final int id;
  final String name;
  final String category;
  final bool isPreset;
  final int? createdBy;
  final String? creatorNickname;
  final int userCount;
  final DateTime? createdAt;

  const AdminTagItem({
    required this.id,
    required this.name,
    required this.category,
    required this.isPreset,
    required this.createdBy,
    required this.creatorNickname,
    required this.userCount,
    required this.createdAt,
  });

  String get creatorDisplay => (creatorNickname != null && creatorNickname!.trim().isNotEmpty)
      ? creatorNickname!.trim()
      : (createdBy != null ? '用户 #$createdBy' : '系统预设');

  factory AdminTagItem.fromJson(Map<String, dynamic> json) {
    return AdminTagItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'CUSTOM',
      isPreset: json['isPreset'] == true,
      createdBy: (json['createdBy'] as num?)?.toInt(),
      creatorNickname: json['creatorNickname']?.toString(),
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }
}
