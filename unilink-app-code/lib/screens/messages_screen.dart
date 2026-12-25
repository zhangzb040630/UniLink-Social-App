import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/utils/format_utils.dart';
import '../features/chat/models/chat_models.dart';
import '../features/chat/providers/realtime_providers.dart';
import '../features/notification/models/notification_models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final inbox = ref.read(inboxProvider);
      ref.read(inboxProvider.notifier).refreshAll(
            silent: inbox.conversationsLoaded && inbox.notificationsLoaded,
          );
    });
  }

  Future<void> _onRefresh() async {
    if (_tab == 0) {
      await ref.read(inboxProvider.notifier).refreshConversations();
    } else {
      await ref.read(inboxProvider.notifier).refreshNotifications();
    }
  }

  Future<void> _openConversation(ConversationItemModel item) async {
    if (item.isPrivate) {
      final peer = item.peerUser;
      if (peer == null) {
        showUniToast(context, '对方信息暂不可用。');
        return;
      }
      await Navigator.of(context).pushNamed(
        '/chat',
        arguments: ChatArgs(
          conversationId: item.id,
          peerUserId: peer.id,
          peerName: peer.nickname,
          peerAvatarUrl: peer.avatarUrl,
          isFriend: item.isFriend ?? false,
          strangerRemaining: item.strangerRemaining,
        ),
      );
    } else if (item.isTeam) {
      final team = item.team;
      await Navigator.of(context).pushNamed(
        '/group-chat',
        arguments: GroupChatArgs(
          conversationId: item.id,
          teamId: team?.id ?? 0,
          teamTitle: team?.title ?? '队伍群聊',
          teamDissolved: item.teamDissolved,
        ),
      );
    }
    if (mounted) {
      unawaited(ref.read(inboxProvider.notifier).refreshConversations(silent: true));
    }
  }

  Future<void> _openNotification(NotificationItemModel item) async {
    if (!item.isRead) {
      unawaited(ref.read(inboxProvider.notifier).markNotificationRead(item.id));
    }
    final nav = Navigator.of(context);
    final targetId = item.targetId;
    switch (item.type) {
      case 'FRIEND_REQUEST':
        await nav.pushNamed('/friend-requests');
        return;
      case 'FRIEND_ACCEPTED':
      case 'FRIEND_REJECTED':
        final uid = item.actor?.id ?? (item.targetType == 'USER' ? targetId : null);
        if (uid != null && uid > 0) {
          await nav.pushNamed('/profile', arguments: ProfileArgs(uid));
        } else {
          await nav.pushNamed('/friends');
        }
        return;
      case 'TEAM_APPLY':
        if (targetId != null && targetId > 0) {
          await nav.pushNamed('/team-approvals', arguments: TeamApprovalsArgs(targetId));
          return;
        }
        break;
      case 'TEAM_APPROVED':
      case 'TEAM_REJECTED':
      case 'TEAM_REMOVED':
      case 'TEAM_DISSOLVED':
      case 'TEAM_LIKE':
      case 'TEAM_FAVORITE':
        if (targetId != null && targetId > 0) {
          await nav.pushNamed('/team-detail', arguments: TeamDetailArgs(targetId));
          return;
        }
        break;
      case 'POST_LIKE':
      case 'POST_COMMENT':
      case 'POST_REPLY':
      case 'POST_FAVORITE':
        if (targetId != null && targetId > 0) {
          await nav.pushNamed('/post-detail', arguments: PostDetailArgs(targetId));
          return;
        }
        break;
    }

    if (item.targetType == 'POST' && targetId != null && targetId > 0) {
      await nav.pushNamed('/post-detail', arguments: PostDetailArgs(targetId));
    } else if (item.targetType == 'TEAM' && targetId != null && targetId > 0) {
      await nav.pushNamed('/team-detail', arguments: TeamDetailArgs(targetId));
    } else if (item.targetType == 'USER' && targetId != null && targetId > 0) {
      await nav.pushNamed('/profile', arguments: ProfileArgs(targetId));
    } else if (item.targetType == 'FRIEND_REQUEST') {
      await nav.pushNamed('/friend-requests');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final inbox = ref.watch(inboxProvider);

    return MainScaffold(
      active: 'messages',
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(kicker: '日光会客厅 · 消息', title: '有人找你。', lead: '慢慢回，不着急。'),
              SegmentedTabs(
                labels: const ['聊天', '通知'],
                selected: _tab,
                unreadDots: [
                  inbox.chatUnreadCount > 0 && _tab == 1,
                  inbox.notificationUnreadCount > 0 && _tab == 0,
                ],
                onChanged: (v) {
                  setState(() => _tab = v);
                  if (v == 1 && !inbox.notificationsLoaded) {
                    ref.read(inboxProvider.notifier).refreshNotifications();
                  }
                },
              ),
              const SizedBox(height: 12),
              if (_tab == 0) _chats(context, inbox) else _notices(context, inbox),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chats(BuildContext context, InboxState inbox) {
    final c = context.c;
    if (inbox.loadingConversations && !inbox.conversationsLoaded) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (inbox.conversationsError != null && inbox.conversations.isEmpty) {
      return _StateCard(
        title: '会话暂时没拉回来',
        subtitle: inbox.conversationsError!,
        actionLabel: '重新加载',
        onAction: () => ref.read(inboxProvider.notifier).refreshConversations(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (inbox.conversations.isEmpty)
          _StateCard(
            title: '还没有对话',
            subtitle: '去广场或队伍里打个招呼，这里就会亮起来。',
            actionLabel: '去广场看看',
            onAction: () => switchMainTab(context, 'plaza'),
          )
        else
          UniListCard(
            children: [
              for (final item in inbox.conversations) _buildConversationRow(context, item),
            ],
          ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AppIcon('shield-check-outline', size: 16, color: c.sage),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '陌生人消息每方最多 3 条，每条不超过 30 字。先慢慢认识，不急着交换联系方式。',
                  style: uiSans(size: 12, color: c.muted, height: 1.65),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConversationRow(BuildContext context, ConversationItemModel item) {
    final c = context.c;
    if (item.isPrivate) {
      final peer = item.peerUser;
      final isFriend = item.isFriend == true;
      return _ChatRow(
        avatar: Avatar(
          avatarInitial(peer?.nickname),
          tone: avatarToneForId(peer?.id ?? item.id),
          imageUrl: peer?.avatarUrl,
          size: 46,
        ),
        name: item.displayName,
        tag: isFriend ? '好友' : '陌生人',
        tagColor: isFriend ? c.sageInk : c.sunSoftInk,
        time: formatRelativeTime(item.updatedAt),
        preview: item.previewText,
        unread: item.unread,
        onTap: () => _openConversation(item),
      );
    }
    return _ChatRow(
      avatar: _TeamAvatar(
        label: avatarInitial(item.team?.title ?? '队'),
        coverUrl: item.team?.coverUrl,
        dissolved: item.teamDissolved,
      ),
      name: item.displayName,
      tag: item.teamDissolved ? '已解散' : '队伍',
      tagColor: c.muted,
      time: formatRelativeTime(item.updatedAt),
      preview: item.previewText,
      unread: item.unread,
      muted: item.teamDissolved,
      onTap: () => _openConversation(item),
    );
  }

  Widget _notices(BuildContext context, InboxState inbox) {
    final c = context.c;
    final hasUnread = inbox.notificationUnreadCount > 0 ||
        inbox.notifications.any((n) => !n.isRead);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '最近的回应，都在这里。',
                  style: uiSans(size: 13, color: c.muted, height: 1.5),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: hasUnread
                    ? () => ref.read(inboxProvider.notifier).markAllNotificationsRead()
                    : null,
                child: SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Text(
                        '全部已读',
                        style: uiSans(
                          size: 13,
                          weight: FontWeight.w600,
                          color: hasUnread ? c.primarySoftInk : c.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (inbox.loadingNotifications && !inbox.notificationsLoaded)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (inbox.notificationsError != null && inbox.notifications.isEmpty)
          _StateCard(
            title: '通知暂时没拉回来',
            subtitle: inbox.notificationsError!,
            actionLabel: '重新加载',
            onAction: () => ref.read(inboxProvider.notifier).refreshNotifications(),
          )
        else if (inbox.notifications.isEmpty)
          const _StateCard(
            title: '暂时没有新通知',
            subtitle: '有好友申请、点赞评论或队伍动态时，会第一时间出现在这里。',
          )
        else ...[
          UniListCard(
            children: [
              for (final item in inbox.notifications) _buildNoticeRow(item),
            ],
          ),
          if (inbox.hasMoreNotifications) ...[
            const SizedBox(height: 12),
            Center(
              child: UniButton(
                inbox.loadingMoreNotifications ? '加载中…' : '加载更多通知',
                kind: UniButtonKind.secondary,
                small: true,
                disabled: inbox.loadingMoreNotifications,
                onTap: () => ref.read(inboxProvider.notifier).loadMoreNotifications(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: Text(
              '点一条通知，会带你去到它说的地方。',
              style: uiSans(size: 12, color: c.muted, height: 1.6),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNoticeRow(NotificationItemModel item) {
    final actorName = item.actor?.nickname ?? '';
    String lead = '';
    String rest = item.content;
    if (actorName.isNotEmpty && item.content.startsWith(actorName)) {
      lead = actorName;
      rest = item.content.substring(actorName.length);
    } else if (actorName.isNotEmpty && item.content.isEmpty) {
      lead = actorName;
      rest = ' 发来一条互动提醒';
    }
    return _NoticeRow(
      icon: item.iconName,
      iconTone: item.iconTone,
      name: lead,
      text: rest,
      time: formatRelativeTime(item.createdAt),
      type: item.categoryLabel,
      unread: !item.isRead,
      onTap: () => _openNotification(item),
    );
  }
}

class _StateCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateCard({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: double.infinity,
      child: UniCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: uiSans(size: 13, color: c.muted, height: 1.65),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              UniButton(actionLabel!, kind: UniButtonKind.soft, small: true, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class _TeamAvatar extends StatelessWidget {
  final String label;
  final String? coverUrl;
  final bool dissolved;

  const _TeamAvatar({
    required this.label,
    this.coverUrl,
    this.dissolved = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fallback = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dissolved ? c.surface3 : null,
        gradient: dissolved
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF223F9B), Color(0xFF4F78F0)],
              ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        label,
        style: uiSerif(
          size: 18,
          weight: FontWeight.w800,
          color: dissolved ? c.muted : const Color(0xFFFFF9ED),
          height: 1,
        ),
      ),
    );
    final resolved = AppConfig.resolveMediaUrl(coverUrl);
    if (resolved.isEmpty || dissolved) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Image.network(
        resolved,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  final Widget avatar;
  final String name, tag, time, preview;
  final Color tagColor;
  final int unread;
  final bool muted;
  final VoidCallback? onTap;

  const _ChatRow({
    required this.avatar,
    required this.name,
    required this.tag,
    required this.tagColor,
    required this.time,
    required this.preview,
    this.unread = 0,
    this.muted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final badgeText = unread > 99 ? '99+' : '$unread';
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: [
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uiSans(
                            size: 16,
                            weight: FontWeight.w600,
                            color: muted ? c.muted : c.ink,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tag,
                        style: uiSans(size: 12, weight: FontWeight.w500, color: tagColor, height: 1.4),
                      ),
                      const Spacer(),
                      Text(time, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uiSans(size: 13, color: c.muted, height: 1.5),
                        ),
                      ),
                      if (unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.coral,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: uiSans(size: 12, weight: FontWeight.w800, color: c.sunInk, height: 1),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: row));
  }
}

class _NoticeRow extends StatelessWidget {
  final String icon, iconTone, name, text, time, type;
  final bool unread;
  final VoidCallback? onTap;

  const _NoticeRow({
    required this.icon,
    required this.iconTone,
    required this.name,
    required this.text,
    required this.time,
    required this.type,
    this.unread = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color tone = c.muted;
    if (iconTone == 'coral') tone = c.coralInk;
    if (iconTone == 'primary') tone = c.primarySoftInk;
    if (iconTone == 'sun') tone = c.sunSoftInk;
    if (iconTone == 'sage') tone = c.sageInk;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 26, height: 28, child: AppIcon(icon, size: 20, color: tone)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    style: uiSans(size: 13, color: unread ? c.ink : c.ink2, height: 1.7),
                    children: [
                      if (name.isNotEmpty)
                        TextSpan(
                          text: name,
                          style: uiSans(
                            size: 13,
                            weight: FontWeight.w700,
                            color: unread ? c.ink : c.ink2,
                            height: 1.7,
                          ),
                        ),
                      TextSpan(text: text),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(time, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    const SizedBox(width: 8),
                    Text(type, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ],
            ),
          ),
          if (unread) ...[
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.coral, shape: BoxShape.circle),
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: content));
  }
}
