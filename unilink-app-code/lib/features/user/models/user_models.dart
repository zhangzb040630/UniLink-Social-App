import '../../auth/models/auth_models.dart';
import '../../post/models/post_models.dart';
import '../../../core/network/page_result.dart';

class UserCardModel {
  final int id;
  final String nickname;
  final String? avatarUrl;
  final String? coverUrl;
  final String gender;
  final int? age;
  final String? city;
  final String? school;
  final String? majorOrJob;
  final String? bio;
  final String? currentStatus;
  final List<TagModel> tags;
  final bool online;

  const UserCardModel({
    required this.id,
    required this.nickname,
    this.avatarUrl,
    this.coverUrl,
    this.gender = 'UNKNOWN',
    this.age,
    this.city,
    this.school,
    this.majorOrJob,
    this.bio,
    this.currentStatus,
    this.tags = const [],
    this.online = false,
  });

  String get metaSummary {
    final parts = <String>[];
    if (gender == 'MALE') parts.add('男');
    if (gender == 'FEMALE') parts.add('女');
    if (age != null) parts.add('$age');
    if (city != null && city!.trim().isNotEmpty) parts.add(city!.trim());
    return parts.join(' · ');
  }

  String get roleSummary {
    final parts = <String>[];
    if (school != null && school!.trim().isNotEmpty) parts.add(school!.trim());
    if (majorOrJob != null && majorOrJob!.trim().isNotEmpty) parts.add(majorOrJob!.trim());
    return parts.join(' · ');
  }

  String get briefSubtitle {
    final parts = <String>[];
    final head = (majorOrJob != null && majorOrJob!.trim().isNotEmpty)
        ? majorOrJob!.trim()
        : (school ?? '').trim();
    if (head.isNotEmpty) parts.add(head);
    if (tags.isNotEmpty) {
      parts.add(tags.take(2).map((t) => t.name).join(' / '));
    }
    return parts.isNotEmpty ? parts.join(' · ') : metaSummary;
  }

  factory UserCardModel.fromJson(Map<String, dynamic> json) {
    final rawTags = (json['tags'] as List?) ?? const [];
    return UserCardModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nickname: json['nickname']?.toString() ?? '用户',
      avatarUrl: json['avatarUrl']?.toString(),
      coverUrl: json['coverUrl']?.toString(),
      gender: json['gender']?.toString() ?? 'UNKNOWN',
      age: (json['age'] as num?)?.toInt(),
      city: json['city']?.toString(),
      school: json['school']?.toString(),
      majorOrJob: json['majorOrJob']?.toString(),
      bio: json['bio']?.toString(),
      currentStatus: json['currentStatus']?.toString(),
      tags: rawTags
          .whereType<Map>()
          .map((e) => TagModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      online: json['online'] == true,
    );
  }

  UserCardModel copyWith({
    String? avatarUrl,
    String? coverUrl,
  }) {
    return UserCardModel(
      id: id,
      nickname: nickname,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      gender: gender,
      age: age,
      city: city,
      school: school,
      majorOrJob: majorOrJob,
      bio: bio,
      currentStatus: currentStatus,
      tags: tags,
      online: online,
    );
  }
}

class UserHomeModel {
  final UserCardModel profile;
  final String relation; // SELF | FRIEND | PENDING_SENT | PENDING_RECEIVED | NONE
  final PageResult<PostCardModel> posts;

  const UserHomeModel({
    required this.profile,
    required this.relation,
    required this.posts,
  });

  factory UserHomeModel.fromJson(Map<String, dynamic> json) {
    return UserHomeModel(
      profile: UserCardModel.fromJson(Map<String, dynamic>.from(json['profile'] as Map)),
      relation: json['relation']?.toString() ?? 'NONE',
      posts: PageResult.fromJson(
        Map<String, dynamic>.from(json['posts'] as Map),
        PostCardModel.fromJson,
      ),
    );
  }
}

class SearchUserItemModel {
  final UserCardModel user;
  final String relation;

  const SearchUserItemModel({required this.user, required this.relation});

  factory SearchUserItemModel.fromJson(Map<String, dynamic> json) {
    return SearchUserItemModel(
      user: UserCardModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      relation: json['relation']?.toString() ?? 'NONE',
    );
  }
}

class SearchTagItemModel {
  final int id;
  final String name;
  final String category;
  final bool isPreset;
  final int userCount;

  const SearchTagItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.isPreset,
    required this.userCount,
  });

  factory SearchTagItemModel.fromJson(Map<String, dynamic> json) {
    return SearchTagItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'INTEREST',
      isPreset: json['isPreset'] == true,
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class RecommendItemModel {
  final UserCardModel user;
  final double score;
  final List<String> reasons;

  const RecommendItemModel({
    required this.user,
    required this.score,
    required this.reasons,
  });

  factory RecommendItemModel.fromJson(Map<String, dynamic> json) {
    final rawReasons = json['reasons'];
    final reasons = <String>[];
    if (rawReasons is List) {
      reasons.addAll(rawReasons.map((e) => e.toString().trim()).where((s) => s.isNotEmpty));
    } else {
      final single = json['reason']?.toString().trim() ?? '';
      if (single.isNotEmpty) {
        reasons.add(single);
      }
    }
    return RecommendItemModel(
      user: UserCardModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      score: (json['score'] as num?)?.toDouble() ?? 0,
      reasons: reasons,
    );
  }
}

class RecommendResponseModel {
  final List<RecommendItemModel> list;
  final bool needMoreTags;
  final String? hint;

  const RecommendResponseModel({
    required this.list,
    required this.needMoreTags,
    this.hint,
  });

  factory RecommendResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = (json['list'] as List?) ?? const [];
    return RecommendResponseModel(
      list: raw
          .whereType<Map>()
          .map((e) => RecommendItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      needMoreTags: json['needMoreTags'] == true,
      hint: json['hint']?.toString(),
    );
  }
}
