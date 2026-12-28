import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/page_result.dart';
import '../../../core/providers.dart';
import '../../user/models/user_models.dart';
import '../data/friend_repository.dart';
import '../models/friend_models.dart';

final friendRepositoryProvider = Provider<FriendRepository>((ref) {
  return FriendRepository(ref.watch(apiClientProvider));
});

/// 并行拉取当前用户的好友 ID 集合与已发送且待处理的好友申请目标 ID 集合。
Future<({Set<int> friendIds, Set<int> sentIds})> loadFriendRelationSets(
  FriendRepository repo,
) async {
  final results = await Future.wait([
    repo.listFriends(),
    repo.listRequests(type: 'sent', page: 1, pageSize: 50),
  ]);
  final friends = results[0] as List<UserCardModel>;
  final sentPage = results[1] as PageResult<FriendRequestModel>;
  return (
    friendIds: friends.map((u) => u.id).toSet(),
    sentIds: sentPage.list
        .where((r) => r.isPending)
        .map((r) => r.toUserId != 0 ? r.toUserId : r.user.id)
        .toSet(),
  );
}
