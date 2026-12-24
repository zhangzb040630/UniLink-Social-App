import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/ws/ws_client.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/session_provider.dart';
import '../../notification/data/notification_repository.dart';
import '../../notification/models/notification_models.dart';
import '../data/chat_repository.dart';
import '../models/chat_models.dart';

export '../../../core/providers.dart' show wsClientProvider;

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.watch(apiClientProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});

class InboxState {
  final List<ConversationItemModel> conversations;
  final bool loadingConversations;
  final bool conversationsLoaded;
  final String? conversationsError;

  final List<NotificationItemModel> notifications;
  final int notificationsTotal;
  final int notificationsPage;
  final bool loadingNotifications;
  final bool loadingMoreNotifications;
  final bool notificationsLoaded;
  final String? notificationsError;
  final int notificationUnreadCount;

  final int? activeConversationId;

  const InboxState({
    this.conversations = const [],
    this.loadingConversations = false,
    this.conversationsLoaded = false,
    this.conversationsError,
    this.notifications = const [],
    this.notificationsTotal = 0,
    this.notificationsPage = 1,
    this.loadingNotifications = false,
    this.loadingMoreNotifications = false,
    this.notificationsLoaded = false,
    this.notificationsError,
    this.notificationUnreadCount = 0,
    this.activeConversationId,
  });

  int get chatUnreadCount => conversations.fold<int>(0, (sum, c) => sum + c.unread);

  int get totalUnreadCount => chatUnreadCount + notificationUnreadCount;

  bool get hasMoreNotifications => notifications.length < notificationsTotal;

  ConversationItemModel? conversationById(int id) {
    for (final item in conversations) {
      if (item.id == id) return item;
    }
    return null;
  }

  InboxState copyWith({
    List<ConversationItemModel>? conversations,
    bool? loadingConversations,
    bool? conversationsLoaded,
    String? conversationsError,
    bool clearConversationsError = false,
    List<NotificationItemModel>? notifications,
    int? notificationsTotal,
    int? notificationsPage,
    bool? loadingNotifications,
    bool? loadingMoreNotifications,
    bool? notificationsLoaded,
    String? notificationsError,
    bool clearNotificationsError = false,
    int? notificationUnreadCount,
    int? activeConversationId,
    bool clearActiveConversationId = false,
  }) {
    return InboxState(
      conversations: conversations ?? this.conversations,
      loadingConversations: loadingConversations ?? this.loadingConversations,
      conversationsLoaded: conversationsLoaded ?? this.conversationsLoaded,
      conversationsError: clearConversationsError
          ? null
          : (conversationsError ?? this.conversationsError),
      notifications: notifications ?? this.notifications,
      notificationsTotal: notificationsTotal ?? this.notificationsTotal,
      notificationsPage: notificationsPage ?? this.notificationsPage,
      loadingNotifications: loadingNotifications ?? this.loadingNotifications,
      loadingMoreNotifications:
          loadingMoreNotifications ?? this.loadingMoreNotifications,
      notificationsLoaded: notificationsLoaded ?? this.notificationsLoaded,
      notificationsError: clearNotificationsError
          ? null
          : (notificationsError ?? this.notificationsError),
      notificationUnreadCount:
          notificationUnreadCount ?? this.notificationUnreadCount,
      activeConversationId: clearActiveConversationId
          ? null
          : (activeConversationId ?? this.activeConversationId),
    );
  }
}

final inboxProvider = NotifierProvider<InboxController, InboxState>(InboxController.new);

final totalUnreadCountProvider = Provider<int>((ref) {
  return ref.watch(inboxProvider.select((s) => s.totalUnreadCount));
});

/// 在应用根部 watch 该 Provider，自动随登录/退出状态管理 WS 连接与收件箱同步。
final realtimeLifecycleProvider = Provider<void>((ref) {
  final ws = ref.read(wsClientProvider);
  final storage = ref.read(tokenStorageProvider);

  Future<void> syncAuthState(AuthState auth) async {
    if (auth.status == AuthStatus.authenticated) {
      final token = await storage.readToken();
      if (token != null && token.isNotEmpty) {
        ws.connect(token);
      }
      unawaited(ref.read(inboxProvider.notifier).refreshAll(silent: true));
    } else if (auth.status == AuthStatus.unauthenticated ||
        auth.status == AuthStatus.needsOnboarding) {
      ws.disconnect();
      ref.read(inboxProvider.notifier).reset();
    }
  }

  ref.listen<AuthState>(sessionProvider, (prev, next) {
    if (prev?.status == next.status && prev?.user?.id == next.user?.id) {
      return;
    }
    unawaited(syncAuthState(next));
  });

  // 若创建时已登录（例如热重载），立即同步一次。
  final current = ref.read(sessionProvider);
  if (current.status == AuthStatus.authenticated) {
    unawaited(syncAuthState(current));
  }
});

class InboxController extends Notifier<InboxState> {
  StreamSubscription<WsFrame>? _frameSub;
  StreamSubscription<WsConnectionState>? _wsStateSub;
  WsConnectionState _lastWsState = WsConnectionState.disconnected;
  bool _disposed = false;

  ChatRepository get _chatRepo => ref.read(chatRepositoryProvider);
  NotificationRepository get _notifRepo => ref.read(notificationRepositoryProvider);
  WsClient get _ws => ref.read(wsClientProvider);

  int? get _myUserId => ref.read(sessionProvider).user?.id;

  @override
  InboxState build() {
    _disposed = false;
    _frameSub?.cancel();
    _wsStateSub?.cancel();

    _frameSub = _ws.frames.listen(_onWsFrame);
    _wsStateSub = _ws.stateStream.listen(_onWsStateChanged);

    ref.onDispose(() {
      _disposed = true;
      _frameSub?.cancel();
      _wsStateSub?.cancel();
    });

    return const InboxState();
  }

  void reset() {
    if (_disposed) return;
    state = const InboxState();
  }

  void setActiveConversation(int conversationId) {
    if (_disposed) return;
    state = state.copyWith(activeConversationId: conversationId);
  }

  void clearActiveConversation(int conversationId) {
    if (_disposed) return;
    if (state.activeConversationId == conversationId) {
      state = state.copyWith(clearActiveConversationId: true);
    }
  }

  Future<void> refreshAll({bool silent = false}) async {
    if (ref.read(sessionProvider).status != AuthStatus.authenticated) return;
    await Future.wait([
      refreshConversations(silent: silent),
      refreshNotifications(silent: silent),
    ]);
  }

  Future<void> refreshConversations({bool silent = false}) async {
    if (ref.read(sessionProvider).status != AuthStatus.authenticated) return;
    if (!silent) {
      state = state.copyWith(
        loadingConversations: true,
        clearConversationsError: true,
      );
    }
    try {
      final page = await _chatRepo.listConversations(page: 1, pageSize: 50);
      final activeId = state.activeConversationId;
      final list = page.list.map((item) {
        if (activeId != null && item.id == activeId && item.unread > 0) {
          return item.copyWith(unread: 0);
        }
        return item;
      }).toList();
      state = state.copyWith(
        conversations: list,
        loadingConversations: false,
        conversationsLoaded: true,
        clearConversationsError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        loadingConversations: false,
        conversationsError: silent ? state.conversationsError : e.message,
      );
    } catch (_) {
      state = state.copyWith(
        loadingConversations: false,
        conversationsError: silent ? state.conversationsError : '会话列表加载失败，请稍后重试。',
      );
    }
  }

  Future<void> refreshNotifications({bool silent = false}) async {
    if (ref.read(sessionProvider).status != AuthStatus.authenticated) return;
    if (!silent) {
      state = state.copyWith(
        loadingNotifications: true,
        clearNotificationsError: true,
      );
    }
    try {
      final pageFuture = _notifRepo.list(page: 1, pageSize: 20);
      final unreadFuture = _notifRepo.unreadCount();
      final page = await pageFuture;
      final unread = await unreadFuture;
      state = state.copyWith(
        notifications: page.list,
        notificationsTotal: page.total,
        notificationsPage: 1,
        notificationUnreadCount: unread,
        loadingNotifications: false,
        notificationsLoaded: true,
        clearNotificationsError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        loadingNotifications: false,
        notificationsError: silent ? state.notificationsError : e.message,
      );
    } catch (_) {
      state = state.copyWith(
        loadingNotifications: false,
        notificationsError: silent ? state.notificationsError : '通知加载失败，请稍后重试。',
      );
    }
  }

  Future<void> loadMoreNotifications() async {
    if (state.loadingMoreNotifications || !state.hasMoreNotifications) return;
    state = state.copyWith(loadingMoreNotifications: true);
    try {
      final nextPage = state.notificationsPage + 1;
      final page = await _notifRepo.list(page: nextPage, pageSize: 20);
      final existingIds = state.notifications.map((e) => e.id).toSet();
      final appended = [
        ...state.notifications,
        ...page.list.where((e) => !existingIds.contains(e.id)),
      ];
      state = state.copyWith(
        notifications: appended,
        notificationsTotal: page.total,
        notificationsPage: nextPage,
        loadingMoreNotifications: false,
      );
    } catch (_) {
      state = state.copyWith(loadingMoreNotifications: false);
    }
  }

  Future<void> markConversationRead(int conversationId, int lastReadMessageId) async {
    if (lastReadMessageId <= 0) return;
    final idx = state.conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1 && state.conversations[idx].unread > 0) {
      final updated = List<ConversationItemModel>.from(state.conversations);
      updated[idx] = updated[idx].copyWith(unread: 0);
      state = state.copyWith(conversations: updated);
    }
    final sentViaWs = _ws.sendRead(
      conversationId: conversationId,
      lastReadMessageId: lastReadMessageId,
    );
    if (!sentViaWs) {
      try {
        await _chatRepo.markRead(conversationId, lastReadMessageId);
      } catch (_) {
        // 忽略后台上报错误，待下次刷新同步
      }
    }
  }

  Future<void> markNotificationRead(int id) async {
    final idx = state.notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !state.notifications[idx].isRead) {
      final updated = List<NotificationItemModel>.from(state.notifications);
      updated[idx] = updated[idx].copyWith(isRead: true);
      state = state.copyWith(
        notifications: updated,
        notificationUnreadCount:
            (state.notificationUnreadCount - 1).clamp(0, 999999),
      );
    }
    try {
      await _notifRepo.markRead(id);
    } catch (_) {
      // 忽略异常，下次刷新校准
    }
  }

  Future<void> markAllNotificationsRead() async {
    if (state.notificationUnreadCount == 0 &&
        state.notifications.every((n) => n.isRead)) {
      return;
    }
    final updated = state.notifications.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(
      notifications: updated,
      notificationUnreadCount: 0,
    );
    try {
      await _notifRepo.markAllRead();
    } catch (_) {
      unawaited(refreshNotifications(silent: true));
    }
  }

  /// 当消息通过 HTTP 降级发送成功时，同步刷新本地会话预览与陌生人剩余条数。
  void applyMessageUpdate(ChatMessageModel msg) {
    _applyIncomingMessage(msg);
  }

  void _onWsStateChanged(WsConnectionState next) {
    final wasDisconnected = _lastWsState != WsConnectionState.connected;
    _lastWsState = next;
    if (wasDisconnected && next == WsConnectionState.connected) {
      // 重连后同步一次未读数与会话列表，补齐离线期间的消息与通知
      unawaited(refreshAll(silent: true));
    }
  }

  void _onWsFrame(WsFrame frame) {
    if (_disposed) return;
    if (frame.type == 'CHAT_MSG') {
      final map = frame.messageMap;
      if (map != null) {
        _applyIncomingMessage(ChatMessageModel.fromJson(map));
      }
    } else if (frame.type == 'NOTIFY') {
      final map = frame.notificationMap;
      if (map != null) {
        _applyIncomingNotification(NotificationItemModel.fromJson(map));
      }
    }
  }

  void _applyIncomingMessage(ChatMessageModel msg) {
    final idx = state.conversations.indexWhere((c) => c.id == msg.conversationId);
    if (idx == -1) {
      unawaited(refreshConversations(silent: true));
      return;
    }
    final existing = state.conversations[idx];
    if (existing.lastMessage?.id == msg.id && msg.id > 0) {
      return;
    }
    final myId = _myUserId;
    final isFromMe = myId != null && msg.senderId == myId;
    final isActive = state.activeConversationId == msg.conversationId;

    var nextUnread = existing.unread;
    if (!isFromMe && !isActive) {
      nextUnread += 1;
    }
    int? nextStrangerRemaining = existing.strangerRemaining;
    if (isFromMe &&
        existing.isPrivate &&
        existing.isFriend == false &&
        nextStrangerRemaining != null) {
      nextStrangerRemaining = (nextStrangerRemaining - 1).clamp(0, 3);
    }

    final updatedItem = existing.copyWith(
      lastMessage: msg,
      unread: nextUnread,
      strangerRemaining: nextStrangerRemaining,
      updatedAt: msg.createdAt ?? DateTime.now(),
    );

    final nextList = List<ConversationItemModel>.from(state.conversations);
    nextList.removeAt(idx);
    nextList.insert(0, updatedItem);
    state = state.copyWith(conversations: nextList);
  }

  void _applyIncomingNotification(NotificationItemModel item) {
    if (state.notifications.any((n) => n.id == item.id)) {
      return;
    }
    final nextList = [item, ...state.notifications];
    state = state.copyWith(
      notifications: nextList,
      notificationsTotal: state.notificationsTotal + 1,
      notificationUnreadCount:
          item.isRead ? state.notificationUnreadCount : state.notificationUnreadCount + 1,
    );
    if (item.affectsConversationMeta) {
      unawaited(refreshConversations(silent: true));
    }
  }
}
