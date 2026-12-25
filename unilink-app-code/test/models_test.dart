import 'package:flutter_test/flutter_test.dart';
import 'package:design_app/features/auth/models/auth_models.dart';
import 'package:design_app/features/post/models/post_models.dart';
import 'package:design_app/features/team/models/team_models.dart';
import 'package:design_app/features/user/models/user_models.dart';

void main() {
  Map<String, dynamic> sampleUserJson({int id = 1, String nickname = '陈野'}) => {
        'id': id,
        'nickname': nickname,
        'avatarUrl': '/uploads/avatar/a.jpg',
        'coverUrl': '/uploads/profile-cover/c.jpg',
        'gender': 'MALE',
        'age': 24,
        'city': '杭州',
        'school': '浙大',
        'majorOrJob': '摄影师',
        'bio': '喜欢慢跑',
        'currentStatus': '今晚西湖见',
        'online': true,
        'tags': [
          {'id': 10, 'name': '夜跑', 'category': 'INTEREST', 'isPreset': true},
        ],
      };

  test('PostCardModel and PostDetailModel parse fields and copyWith updates counts', () {
    final card = PostCardModel.fromJson({
      'id': 101,
      'author': sampleUserJson(),
      'content': '一起夜跑',
      'images': ['/uploads/post/1.jpg', '/uploads/post/2.jpg'],
      'visibility': 'PARTIAL',
      'expiresAt': '2026-12-30T10:00:00Z',
      'createdAt': '2026-12-24T08:00:00',
      'likeCount': 3,
      'favoriteCount': 2,
      'commentCount': 5,
      'liked': false,
      'favorited': true,
      'isAuthor': true,
      'expired': false,
    });
    expect(card.visibilityLabel, '部分好友');
    expect(card.images.length, 2);
    expect(card.createdAt, isNotNull);
    final updated = card.copyWith(liked: true, likeCount: 4);
    expect(updated.liked, isTrue);
    expect(updated.likeCount, 4);
    expect(updated.favorited, isTrue);

    final detail = PostDetailModel.fromJson({
      'id': 101,
      'author': sampleUserJson(),
      'content': '',
      'images': ['/uploads/post/1.jpg'],
      'visibility': 'PRIVATE',
      'likeCount': 1,
      'favoriteCount': 0,
      'commentCount': 0,
      'liked': true,
      'favorited': false,
      'isAuthor': true,
      'expired': true,
    });
    expect(detail.visibilityLabel, '私密');
    expect(detail.expired, isTrue);
    expect(detail.copyWith(favorited: true, favoriteCount: 1).favoriteCount, 1);
  });

  test('CommentModel parses nested topReplies', () {
    final comment = CommentModel.fromJson({
      'id': 200,
      'postId': 101,
      'author': sampleUserJson(id: 2, nickname: '周姨'),
      'content': '几点出发？',
      'createdAt': '2026-12-24T08:10:00Z',
      'canDelete': false,
      'replyCount': 3,
      'topReplies': [
        {
          'id': 201,
          'postId': 101,
          'rootId': 200,
          'author': sampleUserJson(id: 1, nickname: '陈野'),
          'replyToUserId': 2,
          'replyToNickname': '周姨',
          'content': '七点断桥见',
          'createdAt': '2026-12-24T08:12:00Z',
          'canDelete': true,
        },
      ],
    });
    expect(comment.replyCount, 3);
    expect(comment.topReplies.length, 1);
    expect(comment.topReplies.first.replyToNickname, '周姨');
    expect(comment.topReplies.first.canDelete, isTrue);
  });

  test('UserHomeModel and RecommendResponseModel parse accurately', () {
    final home = UserHomeModel.fromJson({
      'profile': sampleUserJson(),
      'relation': 'PENDING_RECEIVED',
      'posts': {'list': [], 'total': 0, 'page': 1, 'pageSize': 20},
    });
    expect(home.relation, 'PENDING_RECEIVED');
    expect(home.profile.metaSummary, '男 · 24 · 杭州');
    expect(home.profile.roleSummary, '浙大 · 摄影师');
    expect(home.profile.coverUrl, '/uploads/profile-cover/c.jpg');
    expect(
      home.profile.copyWith(coverUrl: '/uploads/profile-cover/new.png').coverUrl,
      '/uploads/profile-cover/new.png',
    );

    final meProfile = UserProfileModel.fromJson({
      'userId': 1,
      'nickname': '陈野',
      'avatarUrl': '/uploads/avatar/a.jpg',
      'coverUrl': '/uploads/profile-cover/me.png',
      'gender': 'MALE',
    });
    expect(meProfile.coverUrl, '/uploads/profile-cover/me.png');

    final rec = RecommendResponseModel.fromJson({
      'list': [
        {
          'user': sampleUserJson(id: 3, nickname: '小满'),
          'score': 85,
          'reason': '你们都喜欢 夜跑、摄影',
        },
      ],
      'needMoreTags': true,
      'hint': '再选 2 个标签推荐更准',
    });
    expect(rec.needMoreTags, isTrue);
    expect(rec.hint, '再选 2 个标签推荐更准');
    expect(rec.list.first.reasons, ['你们都喜欢 夜跑、摄影']);
  });

  test('Team models parse full/role/joinType states', () {
    final card = TeamCardModel.fromJson({
      'id': 9,
      'title': '西湖夜跑',
      'leader': sampleUserJson(),
      'memberCount': 6,
      'maxMembers': 6,
      'eventTime': '2026-12-26T11:00:00Z',
      'location': '断桥',
      'visibility': 'PUBLIC',
      'joinType': 'PASSWORD',
      'ended': false,
      'likeCount': 2,
      'favoriteCount': 1,
      'liked': false,
      'favorited': false,
      'myRole': 'MEMBER',
    });
    expect(card.isFull, isTrue);
    expect(card.isMember, isTrue);
    expect(card.joinTypeLabel, '口令加入');

    final detail = TeamDetailModel.fromJson({
      'id': 10,
      'title': '早市慢逛',
      'leader': sampleUserJson(id: 2, nickname: '周姨'),
      'memberCount': 2,
      'maxMembers': 8,
      'visibility': 'PUBLIC',
      'joinType': 'APPROVAL',
      'joinQuestion': '你想看什么？',
      'announcement': '九点集合',
      'ended': false,
      'dissolved': false,
      'likeCount': 0,
      'favoriteCount': 0,
      'liked': false,
      'favorited': false,
      'myRole': 'PENDING',
      'myPendingRequestId': 55,
      'pendingRequestCount': 1,
      'conversationId': 77,
      'members': [
        {'user': sampleUserJson(id: 2, nickname: '周姨'), 'role': 'LEADER'},
      ],
    });
    expect(detail.isPending, isTrue);
    expect(detail.myPendingRequestId, 55);
    expect(detail.joinTypeLabel, '答个小题');
    expect(detail.members.first.role, 'LEADER');

    final req = TeamJoinRequestModel.fromJson({
      'id': 55,
      'teamId': 10,
      'applicant': sampleUserJson(id: 4, nickname: '阿哲'),
      'answer': '我想拍早市',
      'status': 'PENDING',
      'createdAt': '2026-12-24T07:00:00Z',
    });
    expect(req.status, 'PENDING');
    expect(req.applicant.nickname, '阿哲');
  });
}
