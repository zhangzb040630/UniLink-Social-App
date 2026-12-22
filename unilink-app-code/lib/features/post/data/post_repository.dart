import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../models/post_models.dart';

class PostRepository {
  final ApiClient _api;
  PostRepository(this._api);

  Future<PageResult<PostCardModel>> listFeed({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/plaza/posts', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), PostCardModel.fromJson);
  }

  Future<PostDetailModel> getDetail(int id) async {
    final data = await _api.get('/api/posts/$id');
    return PostDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PostDetailModel> createPost({
    String? content,
    List<String> imageUrls = const [],
    required String visibility,
    List<int>? visibleUserIds,
    String? expiresAt,
  }) async {
    final data = await _api.post(
      '/api/posts',
      data: {
        'content': content?.trim() ?? '',
        'imageUrls': imageUrls,
        'visibility': visibility,
        if (visibleUserIds != null && visibleUserIds.isNotEmpty) 'visibleUserIds': visibleUserIds,
        'expiresAt': ?expiresAt,
      },
    );
    return PostDetailModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deletePost(int id) async {
    await _api.delete('/api/posts/$id');
  }

  Future<({bool liked, int likeCount})> likePost(int id) async {
    final data = await _api.post('/api/posts/$id/like') as Map;
    return (liked: data['liked'] == true, likeCount: (data['likeCount'] as num?)?.toInt() ?? 0);
  }

  Future<({bool liked, int likeCount})> unlikePost(int id) async {
    final data = await _api.delete('/api/posts/$id/like') as Map;
    return (liked: data['liked'] == true, likeCount: (data['likeCount'] as num?)?.toInt() ?? 0);
  }

  Future<({bool favorited, int favoriteCount})> favoritePost(int id) async {
    final data = await _api.post('/api/posts/$id/favorite') as Map;
    return (
      favorited: data['favorited'] == true,
      favoriteCount: (data['favoriteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<({bool favorited, int favoriteCount})> unfavoritePost(int id) async {
    final data = await _api.delete('/api/posts/$id/favorite') as Map;
    return (
      favorited: data['favorited'] == true,
      favoriteCount: (data['favoriteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<PageResult<CommentModel>> listComments(int postId, {int page = 1, int pageSize = 20}) async {
    final data = await _api.get(
      '/api/posts/$postId/comments',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), CommentModel.fromJson);
  }

  Future<PageResult<ReplyModel>> listReplies(
    int postId,
    int rootId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final data = await _api.get(
      '/api/posts/$postId/comments/$rootId/replies',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), ReplyModel.fromJson);
  }

  Future<CommentModel> createComment(
    int postId, {
    required String content,
    int? rootId,
    int? replyToUserId,
  }) async {
    final data = await _api.post(
      '/api/posts/$postId/comments',
      data: {
        'content': content.trim(),
        'rootId': ?rootId,
        'replyToUserId': ?replyToUserId,
      },
    );
    return CommentModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteComment(int postId, int commentId) async {
    await _api.delete('/api/posts/$postId/comments/$commentId');
  }

  Future<PageResult<PostCardModel>> listMyPosts({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/me/posts', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), PostCardModel.fromJson);
  }

  Future<PageResult<PostCardModel>> listLikedPosts({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/me/liked/posts', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), PostCardModel.fromJson);
  }

  Future<PageResult<PostCardModel>> listFavoritedPosts({int page = 1, int pageSize = 20}) async {
    final data = await _api.get('/api/me/favorites/posts', queryParameters: {'page': page, 'pageSize': pageSize});
    return PageResult.fromJson(Map<String, dynamic>.from(data as Map), PostCardModel.fromJson);
  }
}
