import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:design_app/core/network/api_client.dart';
import 'package:design_app/core/network/api_exception.dart';
import 'package:design_app/core/storage/token_storage.dart';
import 'package:design_app/core/ws/ws_client.dart';
import 'package:design_app/features/auth/data/auth_repository.dart';
import 'package:design_app/features/chat/data/chat_repository.dart';
import 'package:design_app/features/friend/data/friend_repository.dart';
import 'package:design_app/features/notification/data/notification_repository.dart';
import 'package:design_app/features/post/data/post_repository.dart';
import 'package:design_app/features/team/data/team_repository.dart';
import 'package:design_app/features/user/data/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const _runLiveE2e = bool.fromEnvironment('RUN_LIVE_E2E');
const _stage = String.fromEnvironment('E2E_STAGE', defaultValue: 'part1');
const _stateFile = String.fromEnvironment('E2E_STATE_FILE');

// 合法的 1×1 PNG（含签名、IHDR、IDAT、IEND）
const _tinyPngBytes = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, // IDAT
  0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0, 0x1F,
  0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D,
  0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, // IEND
  0xAE, 0x42, 0x60, 0x82,
];

class _ClientBundle {
  final MemoryTokenStorage storage;
  final ApiClient api;
  final AuthRepository auth;
  final UserRepository user;
  final FriendRepository friend;
  final PostRepository post;
  final TeamRepository team;
  final ChatRepository chat;
  final NotificationRepository notification;

  _ClientBundle._(this.storage, this.api)
      : auth = AuthRepository(api),
        user = UserRepository(api),
        friend = FriendRepository(api),
        post = PostRepository(api),
        team = TeamRepository(api),
        chat = ChatRepository(api),
        notification = NotificationRepository(api);

  factory _ClientBundle.create({String? initialToken}) {
    final storage = MemoryTokenStorage(initialToken);
    final api = ApiClient(tokenStorage: storage);
    return _ClientBundle._(storage, api);
  }
}

Future<WsClient> _connectWs(String token) async {
  final client = WsClient();
  final completer = Completer<void>();
  late StreamSubscription<WsConnectionState> sub;
  sub = client.stateStream.listen((state) {
    if (state == WsConnectionState.connected && !completer.isCompleted) {
      completer.complete();
    }
  });
  client.connect(token);
  await completer.future.timeout(const Duration(seconds: 10));
  await sub.cancel();
  return client;
}

Future<WsFrame> _waitFrame(
  Stream<WsFrame> stream,
  bool Function(WsFrame frame) predicate, {
  String reason = 'frame',
}) {
  return stream
      .firstWhere(predicate)
      .timeout(const Duration(seconds: 10), onTimeout: () => throw TimeoutException('等待 WS $reason 超时'));
}

void main() {
  HttpOverrides? prevHttpOverrides;

  setUpAll(() {
    prevHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
  });

  tearDownAll(() {
    HttpOverrides.global = prevHttpOverrides;
  });

  test(
    'Live E2E part1: dual-account onboarding, chat quota, friends, posts, teams, search, report',
    () async {
      expect(_stateFile, isNotEmpty, reason: '请传入 --dart-define=E2E_STATE_FILE=...');

      final ts = DateTime.now().millisecondsSinceEpoch;
      final tail8 = (ts % 100000000).toString().padLeft(8, '0');
      final shortTs = (ts % 1000000).toString().padLeft(6, '0');
      final password = 'E2ePass_$shortTs';

      final aUsername = 'e2e_a_$shortTs';
      final bUsername = 'e2e_b_$shortTs';
      final cUsername = 'e2e_c_$shortTs';

      final aPhone = '139$tail8';
      final bPhone = '138${((ts + 1) % 100000000).toString().padLeft(8, '0')}';
      final cPhone = '137${((ts + 2) % 100000000).toString().padLeft(8, '0')}';

      final aNickname = 'E2E甲$shortTs';
      final bNickname = 'E2E乙$shortTs';
      final cNickname = 'E2E丙$shortTs';
      const city = '杭州';

      final a = _ClientBundle.create();
      final b = _ClientBundle.create();
      final c = _ClientBundle.create();

      // 1. 注册 + 新手引导（≥3 标签）+ 资料设置 + 进广场
      final aAuth = await a.auth.register(username: aUsername, password: password, phone: aPhone);
      await a.storage.writeToken(aAuth.token);
      final bAuth = await b.auth.register(username: bUsername, password: password, phone: bPhone);
      await b.storage.writeToken(bAuth.token);
      final cAuth = await c.auth.register(username: cUsername, password: password, phone: cPhone);
      await c.storage.writeToken(cAuth.token);

      final tags = await a.auth.listTags();
      expect(tags.length, greaterThanOrEqualTo(3));
      final chosenTagIds = tags.take(3).map((t) => t.id).toList();
      final presetTag = tags.first;

      await a.auth.completeOnboarding(
        tagIds: chosenTagIds,
        customTags: const [],
        currentStatus: 'E2E 冒烟中甲',
      );
      await b.auth.completeOnboarding(
        tagIds: chosenTagIds,
        customTags: const [],
        currentStatus: 'E2E 冒烟中乙',
      );
      await c.auth.completeOnboarding(
        tagIds: chosenTagIds,
        customTags: const [],
        currentStatus: 'E2E 冒烟中丙',
      );

      final aSchool = 'E2E大学$shortTs';
      await a.user.updateProfile(nickname: aNickname, gender: 'MALE', city: city, school: aSchool, currentStatus: 'E2E 甲在线');
      await b.user.updateProfile(nickname: bNickname, gender: 'FEMALE', city: city, currentStatus: 'E2E 乙在线');
      await c.user.updateProfile(nickname: cNickname, gender: 'UNKNOWN', city: '上海', currentStatus: 'E2E 丙在线');

      final plazaCheck = await a.user.searchPlaza(pageSize: 20);
      expect(plazaCheck.list, isNotEmpty);

      // 6 (前半). 好友前推荐命中 B
      final recBefore = await a.user.getRecommendations(refresh: true);
      final bInRec = recBefore.list.where((item) => item.user.id == bAuth.user.id).toList();
      expect(bInRec, isNotEmpty, reason: '共同 3 标签 + 同城应让 B 出现在 A 的推荐中');
      expect(bInRec.first.reasons, isNotEmpty);

      // 2. 广场筛选 -> 用户主页 -> 陌生人私聊额度 -> 加好友 -> 同意 -> 好友不限私聊与发图
      final searchA = await b.user.searchPlaza(city: city, keyword: aSchool);
      expect(searchA.list.any((u) => u.id == aAuth.user.id), isTrue);

      final aHome = await b.user.getUserHome(aAuth.user.id);
      expect(aHome.relation, 'NONE');

      final privateConvId = await b.chat.openPrivate(aAuth.user.id);
      expect(privateConvId, greaterThan(0));

      final wsA = await _connectWs(aAuth.token);
      final wsB = await _connectWs(bAuth.token);
      try {
        // 3 条陌生人消息（<=30 字）
        for (var i = 1; i <= 3; i++) {
          final clientMsgId = 'e2e_s_${shortTs}_$i';
          final text = '陌生人第$i条你好';
          final aRecv = _waitFrame(
            wsA.frames,
            (f) => f.type == 'CHAT_MSG' && f.messageMap?['clientMsgId'] == clientMsgId,
            reason: 'A 接收陌生人消息 $i',
          );
          final bAck = _waitFrame(
            wsB.frames,
            (f) => f.type == 'CHAT_ACK' && f.clientMsgId == clientMsgId,
            reason: 'B 收到 ACK $i',
          );
          expect(
            wsB.sendChat(
              clientMsgId: clientMsgId,
              conversationId: privateConvId,
              msgType: 'TEXT',
              content: text,
            ),
            isTrue,
          );
          await Future.wait([aRecv, bAck]);
        }

        // 第 4 条陌生人消息被拦
        await expectLater(
          () => b.chat.sendMessageHttp(
            privateConvId,
            clientMsgId: 'e2e_s_${shortTs}_4',
            type: 'TEXT',
            content: '第四条应该被拦截',
          ),
          throwsA(isA<ApiException>()),
        );

        // 非好友发图被拦
        final uploadedChatImg = await b.user.uploadImage(
          scene: 'chat',
          bytes: _tinyPngBytes,
          filename: 'e2e_stranger.png',
        );
        expect(uploadedChatImg, startsWith('/uploads/chat/'));
        await expectLater(
          () => b.chat.sendMessageHttp(
            privateConvId,
            clientMsgId: 'e2e_s_img_$shortTs',
            type: 'IMAGE',
            content: uploadedChatImg,
          ),
          throwsA(isA<ApiException>()),
        );

        // B 发起好友申请 -> A 收到通知 -> A 同意 -> 双方成为好友
        final aNotifyFuture = _waitFrame(
          wsA.frames,
          (f) => f.type == 'NOTIFY' && f.notificationMap?['type'] == 'FRIEND_REQUEST',
          reason: 'A 收到好友申请 WS NOTIFY',
        ).catchError((_) => const WsFrame(type: 'FALLBACK', raw: {}));

        await b.friend.sendRequest(aAuth.user.id, message: 'E2E 冒烟加好友');
        await aNotifyFuture;

        final aNotifs = await a.notification.list(pageSize: 50);
        expect(aNotifs.list.any((n) => n.type == 'FRIEND_REQUEST'), isTrue);

        final received = await a.friend.listRequests(type: 'received');
        final req = received.list.firstWhere((r) => r.user.id == bAuth.user.id);
        await a.friend.acceptRequest(req.id);

        final aFriends = await a.friend.listFriends();
        final bFriends = await b.friend.listFriends();
        expect(aFriends.any((u) => u.id == bAuth.user.id), isTrue);
        expect(bFriends.any((u) => u.id == aAuth.user.id), isTrue);

        // 好友后：>30 字长文本 + 图片消息成功
        final longCid = 'e2e_f_long_$shortTs';
        final longText = '成为好友后可以发送超过三十个字的长消息了，这是一条用于验证实时私聊额度的测试文本。';
        final aLongRecv = _waitFrame(
          wsA.frames,
          (f) => f.type == 'CHAT_MSG' && f.messageMap?['clientMsgId'] == longCid,
          reason: 'A 收到好友长文本',
        );
        expect(
          wsB.sendChat(
            clientMsgId: longCid,
            conversationId: privateConvId,
            msgType: 'TEXT',
            content: longText,
          ),
          isTrue,
        );
        await aLongRecv;

        final imgCid = 'e2e_f_img_$shortTs';
        final aImgRecv = _waitFrame(
          wsA.frames,
          (f) => f.type == 'CHAT_MSG' && f.messageMap?['clientMsgId'] == imgCid,
          reason: 'A 收到好友图片消息',
        );
        expect(
          wsB.sendChat(
            clientMsgId: imgCid,
            conversationId: privateConvId,
            msgType: 'IMAGE',
            content: uploadedChatImg,
          ),
          isTrue,
        );
        await aImgRecv;

        final privHistory = await a.chat.listMessages(privateConvId, limit: 20);
        expect(privHistory.any((m) => m.clientMsgId == longCid), isTrue);
        expect(privHistory.any((m) => m.clientMsgId == imgCid && m.isImage), isTrue);

        // 6 (中段). 好友后推荐消失 + 用户/标签搜索
        final recAfter = await a.user.getRecommendations(refresh: true);
        expect(recAfter.list.any((item) => item.user.id == bAuth.user.id), isFalse);

        final userSearch = await a.user.searchUsers(bUsername);
        expect(userSearch.list.any((item) => item.user.id == bAuth.user.id), isTrue);

        final tagSearch = await a.user.searchTags(presetTag.name);
        expect(tagSearch.any((t) => t.id == presetTag.id), isTrue);

        final tagUsers = await a.user.listUsersByTag(presetTag.id);
        expect(tagUsers.list, isNotEmpty);

        // 3. B 发布公开带图动态 -> A 在广场动态流看到并点赞/收藏/评论 -> B 收到通知；仅好友可见
        final postImgUrl = await b.user.uploadImage(
          scene: 'post',
          bytes: _tinyPngBytes,
          filename: 'e2e_post.png',
        );
        expect(postImgUrl, startsWith('/uploads/post/'));

        final publicPost = await b.post.createPost(
          content: 'E2E 公开带图动态 $shortTs',
          imageUrls: [postImgUrl],
          visibility: 'PUBLIC',
        );
        final feed = await a.post.listFeed(pageSize: 20);
        expect(feed.list.any((p) => p.id == publicPost.id), isTrue);

        final liked = await a.post.likePost(publicPost.id);
        expect(liked.liked, isTrue);
        final faved = await a.post.favoritePost(publicPost.id);
        expect(faved.favorited, isTrue);
        await a.post.createComment(publicPost.id, content: 'E2E 评论 $shortTs');

        final bNotifs = await b.notification.list(pageSize: 50);
        expect(bNotifs.list.any((n) => n.type == 'POST_LIKE' && n.targetId == publicPost.id), isTrue);
        expect(bNotifs.list.any((n) => n.type == 'POST_COMMENT' && n.targetId == publicPost.id), isTrue);

        final friendsPost = await b.post.createPost(
          content: 'E2E 仅好友可见 $shortTs',
          visibility: 'FRIENDS',
        );
        final aViewFriendsPost = await a.post.getDetail(friendsPost.id);
        expect(aViewFriendsPost.id, friendsPost.id);

        await expectLater(
          () => c.post.getDetail(friendsPost.id),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
        );

        // 4. 公开-自由加入队伍 + 群聊互发
        final futureIso = DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String();
        final openTitle = 'E2E自由局$shortTs';
        final openTeam = await a.team.createTeam(
          title: openTitle,
          description: 'E2E 自由加入队伍',
          eventTime: futureIso,
          location: '杭州西湖',
          visibility: 'PUBLIC',
          joinType: 'OPEN',
          maxMembers: 10,
        );
        final teamList = await b.team.listTeams(pageSize: 20);
        expect(teamList.list.any((t) => t.id == openTeam.id), isTrue);

        final joinedOpen = await b.team.joinTeam(openTeam.id);
        expect(joinedOpen.isMember, isTrue);
        final groupConvId = joinedOpen.conversationId ?? openTeam.conversationId!;
        expect(groupConvId, greaterThan(0));

        final gCidA = 'e2e_g_a_$shortTs';
        final gCidB = 'e2e_g_b_$shortTs';
        final bRecvG = _waitFrame(
          wsB.frames,
          (f) => f.type == 'CHAT_MSG' && f.messageMap?['clientMsgId'] == gCidA,
          reason: 'B 收到群聊消息',
        );
        final aRecvG = _waitFrame(
          wsA.frames,
          (f) => f.type == 'CHAT_MSG' && f.messageMap?['clientMsgId'] == gCidB,
          reason: 'A 收到群聊消息',
        );
        expect(
          wsA.sendChat(clientMsgId: gCidA, conversationId: groupConvId, msgType: 'TEXT', content: '队长欢迎大家'),
          isTrue,
        );
        expect(
          wsB.sendChat(clientMsgId: gCidB, conversationId: groupConvId, msgType: 'TEXT', content: '收到，准时到'),
          isTrue,
        );
        await Future.wait([bRecvG, aRecvG]);

        final groupHistory = await a.chat.listMessages(groupConvId, limit: 20);
        expect(groupHistory.any((m) => m.clientMsgId == gCidA), isTrue);
        expect(groupHistory.any((m) => m.clientMsgId == gCidB), isTrue);

        // 5. 答题审核队伍 + 密码队伍
        final answerTeam = await a.team.createTeam(
          title: 'E2E答题局$shortTs',
          description: 'E2E 答题审核测试',
          eventTime: futureIso,
          location: '杭州钱江',
          visibility: 'PUBLIC',
          joinType: 'APPROVAL',
          joinQuestion: '你平时每周运动几次？',
          maxMembers: 10,
        );
      await b.team.createJoinRequest(answerTeam.id, '每周三次慢跑');
      final approvals = await a.team.listJoinRequests(answerTeam.id);
        final bReq = approvals.list.firstWhere((r) => r.applicant.id == bAuth.user.id);
        await a.team.approveJoinRequest(answerTeam.id, bReq.id);
        final answerDetailAfter = await b.team.getDetail(answerTeam.id);
        expect(answerDetailAfter.isMember, isTrue);

        const teamPwd = 'UniPass88';
        final pwdTeam = await a.team.createTeam(
          title: 'E2E口令局$shortTs',
          description: 'E2E 密码加入测试',
          eventTime: futureIso,
          location: '杭州滨江',
          visibility: 'PUBLIC',
          joinType: 'PASSWORD',
          password: teamPwd,
          maxMembers: 10,
        );
        await expectLater(
          () => b.team.joinTeam(pwdTeam.id, password: 'WrongPwd9'),
          throwsA(isA<ApiException>()),
        );
        final joinedPwd = await b.team.joinTeam(pwdTeam.id, password: teamPwd);
        expect(joinedPwd.isMember, isTrue);

        // 6 (末段). 队伍搜索
        final teamSearch1 = await b.team.searchTeams(openTitle);
        expect(teamSearch1.list.any((t) => t.id == openTeam.id), isTrue);

        final teamSearch2Raw = await b.api.get(
          '/api/search/teams',
          queryParameters: {'keyword': openTitle},
        ) as Map<String, dynamic>;
        final teamSearch2List = (teamSearch2Raw['list'] as List?) ?? const [];
        expect(teamSearch2List.any((e) => (e as Map)['id'] == openTeam.id), isTrue);

        // 7 (前半). A 举报 B 的公开动态
        await a.friend.submitReport(
          targetType: 'POST',
          targetId: publicPost.id,
          reason: 'SPAM',
          description: 'E2E 冒烟举报测试',
        );

        // 写入状态供 Admin part2 与 App part3 使用
        final file = File(_stateFile);
        await file.parent.create(recursive: true);
        await file.writeAsString(
          jsonEncode({
            'postPublicId': publicPost.id,
            'userAUsername': aUsername,
            'userAPassword': password,
            'userAToken': aAuth.token,
            'userCId': cAuth.user.id,
            'userCUsername': cUsername,
            'userCPassword': password,
            'userCToken': cAuth.token,
          }),
        );
      } finally {
        wsA.dispose();
        wsB.dispose();
      }
    },
    skip: !_runLiveE2e || _stage != 'part1',
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'Live E2E part3: post deleted by admin and banned user kicked offline',
    () async {
      expect(_stateFile, isNotEmpty, reason: '请传入 --dart-define=E2E_STATE_FILE=...');
      final state = jsonDecode(await File(_stateFile).readAsString()) as Map<String, dynamic>;

      final postPublicId = (state['postPublicId'] as num).toInt();
      final userAToken = state['userAToken'] as String;
      final userCToken = state['userCToken'] as String;
      final userCUsername = state['userCUsername'] as String;
      final userCPassword = state['userCPassword'] as String;

      final a = _ClientBundle.create(initialToken: userAToken);
      final c = _ClientBundle.create(initialToken: userCToken);

      // 7 (末段). 被管理员下架的动态在 App 端不可见
      await expectLater(
        () => a.post.getDetail(postPublicId),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );
      final feed = await a.post.listFeed(pageSize: 50);
      expect(feed.list.any((p) => p.id == postPublicId), isFalse);

      // 8 (末段). 被封禁用户 C 已被踢下线且无法再次登录
      await expectLater(
        () => c.auth.me(notifyUnauthorized: false),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      await expectLater(
        () => c.auth.login(username: userCUsername, password: userCPassword),
        throwsA(isA<ApiException>()),
      );
    },
    skip: !_runLiveE2e || _stage != 'part3',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
