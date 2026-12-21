import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class _GroupMsg {
  final String? sender, avatar, tone, text;
  final bool me, photo;
  const _GroupMsg({this.sender, this.avatar, this.tone, this.text, this.me = false, this.photo = false});
}

class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({super.key});
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_GroupMsg> _messages = const [
    _GroupMsg(sender: '陈野', avatar: '野', tone: 'sun', text: '今晚 19:00 断桥见，大家穿亮一点，方便认人。'),
    _GroupMsg(sender: '阿禾', avatar: '禾', tone: 'sage', text: '收到！我会提前十分钟到。'),
    _GroupMsg(sender: '阿禾', avatar: '禾', tone: 'sage', photo: true),
    _GroupMsg(sender: '小舟', avatar: '舟', tone: 'coral', text: '第一次跑 5 公里，有点紧张哈哈。'),
    _GroupMsg(sender: '陈野', avatar: '野', tone: 'sun', text: '没关系，我压最慢的配速，不会丢下任何人。'),
    _GroupMsg(me: true, text: '好呀，那我也来。零基础可以吗？'),
  ].toList();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(_GroupMsg(me: true, text: text));
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                IconCircleButton('arrow-left-outline', onTap: () => Navigator.of(context).pushReplacementNamed('/team-detail')),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF223F9B), Color(0xFF4F78F0)],
                          ),
                        ),
                        child: Text('跑', style: uiSerif(size: 16, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('今晚西湖夜跑 · 5km', maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.35)),
                            const SizedBox(height: 1),
                            Text('5 位成员 · 刚刚活跃', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(width: 44, height: 44),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AppIcon('bell-outline', size: 16, color: c.primarySoftInk),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: uiSans(size: 12, color: c.ink2, height: 1.65),
                      children: [
                        TextSpan(text: '队长公告：', style: uiSans(size: 12, weight: FontWeight.w700, color: c.ink, height: 1.65)),
                        const TextSpan(text: '今晚 19:00 断桥集合，穿亮一点，跑前吃点东西。'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              children: [
                // CSS 中 .msg-date 的 margin-bottom:14px 会与首条 .msg-row 的 margin-top:10px 折叠，
                // 这里保留 4px + 首条消息自身的 10px，合计 14px，避免整体比设计稿低 10px。
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Center(child: Text('今天 18:02', style: uiSans(size: 12, color: c.muted, height: 1.5))),
                ),
                for (final m in _messages) _msgRow(context, m),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 9, 20, 7),
            decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: UniTextField(
                      controller: _input,
                      hint: '和队友说点什么…',
                      maxLength: 1000,
                      borderRadius: 24,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _input.text.trim().isNotEmpty ? _send : null,
                  child: Opacity(
                    opacity: _input.text.trim().isNotEmpty ? 1 : 0.42,
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        boxShadow: _input.text.trim().isNotEmpty ? c.buttonEdge : null,
                      ),
                      child: AppIcon('send-outline', size: 22, color: c.primaryInk),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _msgRow(BuildContext context, _GroupMsg m) {
    final c = context.c;
    if (m.photo) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Avatar(m.avatar ?? '野', tone: m.tone ?? 'sun', size: 32),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                  child: Text(m.sender ?? '', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.4)),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(6),
                      bottomRight: Radius.circular(18),
                    ),
                    border: Border.all(color: c.line),
                    boxShadow: c.shadowSm,
                  ),
                  child: const SizedBox(width: 188, height: 136, child: ArtPanel('lake')),
                ),
              ],
            ),
          ],
        ),
      );
    }
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 287),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: m.me ? c.primary : c.surface,
        border: m.me ? null : Border.all(color: c.line),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(m.me ? 18 : 6),
          bottomRight: Radius.circular(m.me ? 6 : 18),
        ),
        boxShadow: c.shadowSm,
      ),
      // 静态 TTF 比设计稿的可变字体略宽，收一点字距让 16px 气泡文案的断行位置与设计稿一致。
      child: Text(m.text ?? '', style: uiSans(size: 16, color: m.me ? c.primaryInk : c.ink, height: 1.6, letterSpacing: -0.4)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: m.me ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!m.me) ...[
            Avatar(m.avatar ?? '野', tone: m.tone ?? 'sun', size: 32),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                  child: Text(m.sender ?? '', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.4)),
                ),
                bubble,
              ],
            ),
          ] else
            Flexible(child: bubble),
        ],
      ),
    );
  }
}
