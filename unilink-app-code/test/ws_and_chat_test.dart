import 'dart:async';
import 'dart:convert';

import 'package:design_app/core/ws/ws_client.dart';
import 'package:design_app/features/auth/models/auth_models.dart';
import 'package:design_app/features/auth/providers/session_provider.dart';
import 'package:design_app/features/chat/models/chat_models.dart';
import 'package:design_app/features/chat/providers/realtime_providers.dart';
import 'package:design_app/features/notification/models/notification_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWsSink implements WebSocketSink {
  final List<dynamic> sent = [];
  bool closed = false;
  final _done = Completer<void>();

  @override
  void add(dynamic data) {
    sent.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<dynamic> stream) => stream.forEach(add);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    closed = true;
    if (!_done.isCompleted) _done.complete();
  }

  @override
  Future<void> get done => _done.future;
}

class _FakeWebSocketChannel implements WebSocketChannel {
  final StreamController<dynamic> incoming = StreamController<dynamic>.broadcast();
  final _FakeWsSink fakeSink = _FakeWsSink();

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  WebSocketSink get sink => fakeSink;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  int? get closeCode => fakeSink.closed ? 1000 : null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  void pushJson(Map<String, dynamic> data) {
    incoming.add(jsonEncode(data));
  }

  void simulateDrop() {
    incoming.close();
  }
}

class _StubSessionController extends SessionController {
  final AuthState initial;
  _StubSessionController(this.initial);

  @override
  AuthState build() => initial;
}

void main() {
  test('WsClient connects with token, sends PING/CHAT_SEND/READ, parses frames, and reconnects on drop', () async {
    final channels = <_FakeWebSocketChannel>[];
    final uris = <Uri>[];

    final client = WsClient(
      connector: (uri) {
        uris.add(uri);
        final ch = _FakeWebSocketChannel();
        channels.add(ch);
        return ch;
      },
      heartbeatInterval: const Duration(milliseconds: 60),
      baseReconnectDelay: const Duration(milliseconds: 40),
    );

    final received = <WsFrame>[];
    final sub = client.frames.listen(received.add);

    client.connect('jwt-token-123');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(uris.length, 1);
    expect(uris.first.path, endsWith('/ws'));
    expect(uris.first.queryParameters['token'], 'jwt-token-123');
    expect(client.isConnected, isTrue);

    // 验证 CHAT_SEND 和 READ 协议帧
    final okSend = client.sendChat(
      clientMsgId: 'c1',
      conversationId: 12,
      msgType: 'TEXT',
      content: '你好',
    );
    final okRead = client.sendRead(conversationId: 12, lastReadMessageId: 99);
    expect(okSend, isTrue);
    expect(okRead, isTrue);

    final sentPayloads = channels.first.fakeSink.sent
        .map((e) => Map<String, dynamic>.from(jsonDecode(e as String) as Map))
        .toList();
    expect(sentPayloads[0]['type'], 'CHAT_SEND');
    expect((sentPayloads[0]['payload'] as Map)['clientMsgId'], 'c1');
    expect((sentPayloads[0]['payload'] as Map)['conversationId'], 12);
    expect((sentPayloads[0]['payload'] as Map)['type'], 'TEXT');
    expect(sentPayloads[1]['type'], 'READ');
    expect((sentPayloads[1]['payload'] as Map)['lastReadMessageId'], 99);

    // 等待心跳 PING
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(
      channels.first.fakeSink.sent.any((e) => (jsonDecode(e as String) as Map)['type'] == 'PING'),
      isTrue,
    );

    // 推送服务端帧
    channels.first.pushJson({
      'type': 'CHAT_ACK',
      'clientMsgId': 'c1',
      'messageId': 501,
      'createdAt': '2026-12-24T09:00:00Z',
    });
    channels.first.pushJson({
      'type': 'ERROR',
      'code': 50001,
      'message': '非好友最多发送 3 条消息',
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(received.length, 2);
    expect(received[0].type, 'CHAT_ACK');
    expect(received[0].messageId, 501);
    expect(received[1].type, 'ERROR');
    expect(received[1].errorCode, 50001);

    // 模拟断线触发自动重连
    channels.first.simulateDrop();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(channels.length, greaterThanOrEqualTo(2));
    expect(client.isConnected, isTrue);

    // 主动断开不再重连
    final countBeforeDisconnect = channels.length;
    client.disconnect();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(channels.length, countBeforeDisconnect);
    expect(client.isConnected, isFalse);

    await sub.cancel();
    client.dispose();
  });

  test('Chat and notification models parse fields and all 14 notification types map cleanly', () {
    final conv = ConversationItemModel.fromJson({
      'id': 88,
      'type': 'PRIVATE',
      'peerUser': {'id': 2, 'nickname': '陈野', 'online': true, 'tags': []},
      'lastMessage': {
        'id': 300,
        'conversationId': 88,
        'senderId': 2,
        'type': 'IMAGE',
        'content': '/uploads/chat/x.jpg',
        'clientMsgId': 'm1',
        'createdAt': '2026-12-24T08:30:00Z',
      },
      'unread': 2,
      'isFriend': false,
      'strangerRemaining': 1,
      'teamDissolved': false,
      'updatedAt': '2026-12-24T08:30:00Z',
    });
    expect(conv.isPrivate, isTrue);
    expect(conv.displayName, '陈野');
    expect(conv.previewText, '[图片]');
    expect(conv.strangerRemaining, 1);

    const all14Types = [
      'FRIEND_REQUEST',
      'FRIEND_ACCEPTED',
      'FRIEND_REJECTED',
      'TEAM_APPLY',
      'TEAM_APPROVED',
      'TEAM_REJECTED',
      'TEAM_REMOVED',
      'TEAM_DISSOLVED',
      'POST_LIKE',
      'POST_COMMENT',
      'POST_REPLY',
      'POST_FAVORITE',
      'TEAM_LIKE',
      'TEAM_FAVORITE',
    ];
    for (final t in all14Types) {
      final n = NotificationItemModel.fromJson({
        'id': 1,
        'type': t,
        'content': '测试通知',
        'isRead': false,
        'createdAt': '2026-12-24T08:00:00Z',
      });
      expect(n.iconName, isNotEmpty);
      expect(n.categoryLabel, isNot('系统'));
    }
  });

  test('InboxController updates totalUnreadCount on live CHAT_MSG and NOTIFY frames', () async {
    late _FakeWebSocketChannel channel;
    final ws = WsClient(
      connector: (_) {
        channel = _FakeWebSocketChannel();
        return channel;
      },
      heartbeatInterval: const Duration(seconds: 60),
    );
    ws.connect('test-token');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final me = MeUser.fromJson({
      'id': 1,
      'username': 'alice',
      'phone': '13800138000',
      'role': 'USER',
      'onboardingDone': true,
      'profile': {
        'userId': 1,
        'nickname': '阿满',
        'gender': 'FEMALE',
        'tags': [],
      },
    });

    final container = ProviderContainer(
      overrides: [
        wsClientProvider.overrideWithValue(ws),
        sessionProvider.overrideWith(() => _StubSessionController(AuthState.authenticated(me))),
      ],
    );
    addTearDown(() {
      container.dispose();
      ws.dispose();
    });

    final notifier = container.read(inboxProvider.notifier);
    // 预置两条会话
    notifier.state = InboxState(
      conversations: [
        ConversationItemModel(
          id: 10,
          type: 'PRIVATE',
          unread: 1,
          isFriend: false,
          strangerRemaining: 3,
        ),
        ConversationItemModel(
          id: 20,
          type: 'TEAM',
          unread: 0,
        ),
      ],
      conversationsLoaded: true,
      notificationUnreadCount: 0,
    );

    expect(container.read(totalUnreadCountProvider), 1);

    // 收到会话 20 的他人消息：未读 +1 且置顶
    channel.pushJson({
      'type': 'CHAT_MSG',
      'message': {
        'id': 1001,
        'conversationId': 20,
        'senderId': 2,
        'type': 'TEXT',
        'content': '今晚出发！',
        'clientMsgId': 'g1',
        'createdAt': '2026-12-24T09:10:00Z',
      },
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(inboxProvider).conversations.first.id, 20);
    expect(container.read(inboxProvider).conversations.first.unread, 1);
    expect(container.read(totalUnreadCountProvider), 2);

    // 将会话 20 设为当前打开会话，再收到新消息不应增加未读
    notifier.setActiveConversation(20);
    channel.pushJson({
      'type': 'CHAT_MSG',
      'message': {
        'id': 1002,
        'conversationId': 20,
        'senderId': 3,
        'type': 'TEXT',
        'content': '收到！',
        'clientMsgId': 'g2',
        'createdAt': '2026-12-24T09:11:00Z',
      },
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(inboxProvider).conversations.first.unread, 1);
    expect(container.read(totalUnreadCountProvider), 2);

    // 收到 NOTIFY 帧：通知未读 +1，总未读 +1
    channel.pushJson({
      'type': 'NOTIFY',
      'notification': {
        'id': 77,
        'type': 'POST_LIKE',
        'targetType': 'POST',
        'targetId': 5,
        'content': '陈野 赞了你的动态',
        'isRead': false,
        'createdAt': '2026-12-24T09:12:00Z',
      },
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(inboxProvider).notificationUnreadCount, 1);
    expect(container.read(totalUnreadCountProvider), 3);

    // 上报已读后会话 20 未读清零
    await notifier.markConversationRead(20, 1002);
    expect(container.read(inboxProvider).conversations.first.unread, 0);
    expect(container.read(totalUnreadCountProvider), 2);
  });
}
