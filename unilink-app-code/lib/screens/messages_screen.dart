import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  int _tab = 0;
  bool _hasUnread = true;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'messages',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(kicker: '日光会客厅 · 消息', title: '有人找你。', lead: '慢慢回，不着急。'),
            SegmentedTabs(
              labels: const ['聊天', '通知'],
              selected: _tab,
              unreadDots: [false, _hasUnread && _tab == 0],
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 12),
            if (_tab == 0) _chats(context) else _notices(context),
          ],
        ),
      ),
    );
  }

  Widget _chats(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UniListCard(
          children: [
            _ChatRow(
              avatar: const Avatar('野', tone: 'sun', size: 46),
              name: '陈野',
              tag: '陌生人',
              tagColor: c.sunSoftInk,
              time: '19:42',
              preview: '今晚西湖边，慢慢跑，等你一起。',
              unread: 2,
              onTap: () => Navigator.of(context).pushNamed('/chat'),
            ),
            _ChatRow(
              avatar: _TeamAvatar(label: '跑'),
              name: '今晚西湖夜跑 · 5km',
              tag: '队伍',
              tagColor: c.muted,
              time: '18:05',
              preview: '陈野：今晚 19:00 断桥见，记得穿亮一点。',
              onTap: () => Navigator.of(context).pushNamed('/group-chat'),
            ),
            _ChatRow(
              avatar: _TeamAvatar(label: '游', dissolved: true),
              name: '周末桌游局',
              tag: '已解散',
              tagColor: c.muted,
              time: '昨天',
              preview: '群聊已解散，记录只读。',
              muted: true,
            ),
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

  Widget _notices(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
          child: Row(
            children: [
              Expanded(child: Text('最近的回应，都在这里。', style: uiSans(size: 13, color: c.muted, height: 1.5))),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _hasUnread ? () => setState(() => _hasUnread = false) : null,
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
                          color: _hasUnread ? c.primarySoftInk : c.muted,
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
        UniListCard(
          children: [
            _NoticeRow(
              icon: 'heart-outline',
              iconTone: 'coral',
              name: '周姨',
              text: ' 评论了你的动态：“我也想去夜跑，几点出发呀？”',
              time: '5 分钟前',
              type: '动态',
              unread: _hasUnread,
              onTap: () => Navigator.of(context).pushNamed('/post-detail'),
            ),
            _NoticeRow(
              icon: 'users-outline',
              iconTone: 'primary',
              name: '陈野',
              text: ' 发布了队伍公告：“今晚 19:00 断桥集合，零基础也能跟上。”',
              time: '1 小时前',
              type: '队伍',
              onTap: () => Navigator.of(context).pushNamed('/team-detail'),
            ),
            _NoticeRow(
              icon: 'thumb-up-outline',
              iconTone: 'sun',
              name: '小满',
              text: ' 赞了你的动态“今晚想跑 5 公里，有人同行吗？”',
              time: '3 小时前',
              type: '动态',
              onTap: () => showUniToast(context, '这条通知对应的动态会在完整版本里展开。'),
            ),
            _NoticeRow(
              icon: 'bell-outline',
              iconTone: 'sage',
              name: '欢迎来到日光会客厅。',
              text: '你选好了 3 个标签，广场已经为你亮灯。',
              time: '昨天',
              type: '系统',
              nameBold: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Text('点一条通知，会带你去到它说的地方。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
        ),
      ],
    );
  }
}

class _TeamAvatar extends StatelessWidget {
  final String label;
  final bool dissolved;
  const _TeamAvatar({required this.label, this.dissolved = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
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
        style: uiSerif(size: 18, weight: FontWeight.w800, color: dissolved ? c.muted : const Color(0xFFFFF9ED), height: 1),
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
                      Text(tag, style: uiSans(size: 12, weight: FontWeight.w500, color: tagColor, height: 1.4)),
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
                          decoration: BoxDecoration(color: c.coral, borderRadius: BorderRadius.circular(999)),
                          child: Text('$unread', style: uiSans(size: 12, weight: FontWeight.w800, color: c.sunInk, height: 1)),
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
  final bool unread, nameBold;
  final VoidCallback? onTap;
  const _NoticeRow({
    required this.icon,
    required this.iconTone,
    required this.name,
    required this.text,
    required this.time,
    required this.type,
    this.unread = false,
    this.nameBold = false,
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
              child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.coral, shape: BoxShape.circle)),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: content));
  }
}
