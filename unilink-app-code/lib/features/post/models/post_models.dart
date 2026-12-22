import '../../../core/utils/format_utils.dart';
import '../../user/models/user_models.dart';

class PostCardModel {
  final int id;
  final UserCardModel author;
  final String content;
  final List<String> images;
  final String visibility;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final int likeCount;
  final int favoriteCount;
  final int commentCount;
  final bool liked;
  final bool favorited;
  final bool isAuthor;
  final bool expired;
  final DateTime? likedAt;
  final DateTime? favoritedAt;

  const PostCardModel({
    required this.id,
    required this.author,
    required this.content,
    required this.images,
    required this.visibility,
    this.expiresAt,
    this.createdAt,
    required this.likeCount,
    required this.favoriteCount,
    required this.commentCount,
    required this.liked,
    required this.favorited,
    required this.isAuthor,
    required this.expired,
    this.likedAt,
    this.favoritedAt,
  });

  String get visibilityLabel => switch (visibility) {
        'PUBLIC' => '公开',
        'FRIENDS' => '仅好友',
        'PARTIAL' => '部分好友',
        'PRIVATE' => '私密',
        _ => visibility,
      };

  PostCardModel copyWith({
    int? likeCount,
    int? favoriteCount,
    int? commentCount,
    bool? liked,
    bool? favorited,
  }) {
    return PostCardModel(
      id: id,
      author: author,
      content: content,
      images: images,
      visibility: visibility,
      expiresAt: expiresAt,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      commentCount: commentCount ?? this.commentCount,
      liked: liked ?? this.liked,
      favorited: favorited ?? this.favorited,
      isAuthor: isAuthor,
      expired: expired,
      likedAt: likedAt,
      favoritedAt: favoritedAt,
    );
  }

  factory PostCardModel.fromJson(Map<String, dynamic> json) {
    final imgs = (json['images'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    return PostCardModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      author: UserCardModel.fromJson(Map<String, dynamic>.from(json['author'] as Map)),
      content: json['content']?.toString() ?? '',
      images: imgs,
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      expiresAt: parseUtcDateTime(json['expiresAt']),
      createdAt: parseUtcDateTime(json['createdAt']),
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
      liked: json['liked'] == true,
      favorited: json['favorited'] == true,
      isAuthor: json['isAuthor'] == true,
      expired: json['expired'] == true,
      likedAt: parseUtcDateTime(json['likedAt']),
      favoritedAt: parseUtcDateTime(json['favoritedAt']),
    );
  }
}

class PostDetailModel {
  final int id;
  final UserCardModel author;
  final String content;
  final List<String> images;
  final String visibility;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final int likeCount;
  final int favoriteCount;
  final int commentCount;
  final bool liked;
  final bool favorited;
  final bool isAuthor;
  final bool expired;

  const PostDetailModel({
    required this.id,
    required this.author,
    required this.content,
    required this.images,
    required this.visibility,
    this.expiresAt,
    this.createdAt,
    required this.likeCount,
    required this.favoriteCount,
    required this.commentCount,
    required this.liked,
    required this.favorited,
    required this.isAuthor,
    required this.expired,
  });

  String get visibilityLabel => switch (visibility) {
        'PUBLIC' => '公开',
        'FRIENDS' => '仅好友',
        'PARTIAL' => '部分好友',
        'PRIVATE' => '私密',
        _ => visibility,
      };

  PostDetailModel copyWith({
    int? likeCount,
    int? favoriteCount,
    int? commentCount,
    bool? liked,
    bool? favorited,
  }) {
    return PostDetailModel(
      id: id,
      author: author,
      content: content,
      images: images,
      visibility: visibility,
      expiresAt: expiresAt,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      commentCount: commentCount ?? this.commentCount,
      liked: liked ?? this.liked,
      favorited: favorited ?? this.favorited,
      isAuthor: isAuthor,
      expired: expired,
    );
  }

  factory PostDetailModel.fromJson(Map<String, dynamic> json) {
    final imgs = (json['images'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    return PostDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      author: UserCardModel.fromJson(Map<String, dynamic>.from(json['author'] as Map)),
      content: json['content']?.toString() ?? '',
      images: imgs,
      visibility: json['visibility']?.toString() ?? 'PUBLIC',
      expiresAt: parseUtcDateTime(json['expiresAt']),
      createdAt: parseUtcDateTime(json['createdAt']),
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
      liked: json['liked'] == true,
      favorited: json['favorited'] == true,
      isAuthor: json['isAuthor'] == true,
      expired: json['expired'] == true,
    );
  }
}

class ReplyModel {
  final int id;
  final int postId;
  final int rootId;
  final UserCardModel author;
  final int? replyToUserId;
  final String? replyToNickname;
  final String content;
  final DateTime? createdAt;
  final bool canDelete;

  const ReplyModel({
    required this.id,
    required this.postId,
    required this.rootId,
    required this.author,
    this.replyToUserId,
    this.replyToNickname,
    required this.content,
    this.createdAt,
    required this.canDelete,
  });

  factory ReplyModel.fromJson(Map<String, dynamic> json) {
    return ReplyModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      postId: (json['postId'] as num?)?.toInt() ?? 0,
      rootId: (json['rootId'] as num?)?.toInt() ?? 0,
      author: UserCardModel.fromJson(Map<String, dynamic>.from(json['author'] as Map)),
      replyToUserId: (json['replyToUserId'] as num?)?.toInt(),
      replyToNickname: json['replyToNickname']?.toString(),
      content: json['content']?.toString() ?? '',
      createdAt: parseUtcDateTime(json['createdAt']),
      canDelete: json['canDelete'] == true,
    );
  }
}

class CommentModel {
  final int id;
  final int postId;
  final int? rootId;
  final UserCardModel author;
  final int? replyToUserId;
  final String? replyToNickname;
  final String content;
  final DateTime? createdAt;
  final bool canDelete;
  final int replyCount;
  final List<ReplyModel> topReplies;

  const CommentModel({
    required this.id,
    required this.postId,
    this.rootId,
    required this.author,
    this.replyToUserId,
    this.replyToNickname,
    required this.content,
    this.createdAt,
    required this.canDelete,
    required this.replyCount,
    required this.topReplies,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawReplies = (json['topReplies'] as List?) ?? const [];
    return CommentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      postId: (json['postId'] as num?)?.toInt() ?? 0,
      rootId: (json['rootId'] as num?)?.toInt(),
      author: UserCardModel.fromJson(Map<String, dynamic>.from(json['author'] as Map)),
      replyToUserId: (json['replyToUserId'] as num?)?.toInt(),
      replyToNickname: json['replyToNickname']?.toString(),
      content: json['content']?.toString() ?? '',
      createdAt: parseUtcDateTime(json['createdAt']),
      canDelete: json['canDelete'] == true,
      replyCount: (json['replyCount'] as num?)?.toInt() ?? 0,
      topReplies: rawReplies
          .whereType<Map>()
          .map((e) => ReplyModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
