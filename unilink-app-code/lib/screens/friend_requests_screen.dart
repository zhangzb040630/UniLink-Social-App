import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FriendRequestsScreen extends StatefulWidget {
  const FriendRequestsScreen({super.key});
  @override
  State<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends State<FriendRequestsScreen> {
  int _tab = 0;
  final Map<String, String> _received = {'阿禾': '', '老程': ''};
  final Map<String, String> _sent = {'陈野': '', '周姨': 'accepted'};

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pending = _received.values.where((v) => v.isEmpty).length;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '好友申请', onBack: () => Navigator.of(context).pushReplacementNamed('/friends')),
            SegmentedTabs(
              labels: const ['收到的', '发出的'],
              counts: [pending, _sent.length],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 12),
            if (_tab == 0) _receivedPanel(context) else _sentPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _receivedPanel(BuildContext context) {
    final c = context.c;
    final data = [
      ('阿禾', '禾', 'sage', '女 · 25 · 杭州 · 2 小时前', '“看到你也想找人一起夜跑，我也住西湖区，周末可以一起吗？”'),
      ('老程', '程', 'teal', '男 · 60 · 杭州 · 昨天', '“看到你也喜欢摄影，我刚开始学手机摄影，能一起走走吗？”'),
    ];
    final allHandled = _received.values.every((v) => v.isNotEmpty);
    return Column(
      children: [
        for (final d in data) ...[
          if (d.$1 != '阿禾') const SizedBox(height: 12),
          _card(context, d.$1, d.$2, d.$3, d.$4, d.$5),
        ],
        if (allHandled) ...[
          const SizedBox(height: 12),
          Text('收到的申请都回应过了。', style: uiSans(size: 13, color: c.muted, height: 1.6)),
        ],
        const SizedBox(height: 16),
        Text('同意后，你们会出现在彼此的好友列表里，也可以自由聊天。', textAlign: TextAlign.center, style: uiSans(size: 12, color: c.muted, height: 1.65)),
      ],
    );
  }

  Widget _card(BuildContext context, String name, String avatar, String tone, String sub, String msg) {
    final c = context.c;
    final state = _received[name] ?? '';
    return UniCard(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(avatar, tone: tone, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                    const SizedBox(height: 2),
                    Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
            child: Text(msg, style: uiSans(size: 14, color: c.ink, height: 1.7)),
          ),
          const SizedBox(height: 11),
          if (state.isEmpty)
            Row(
              children: [
                Expanded(
                  child: UniButton('同意', kind: UniButtonKind.soft, small: true, onTap: () => setState(() => _received[name] = 'accepted')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: UniButton('婉拒', kind: UniButtonKind.secondary, small: true, onTap: () => setState(() => _received[name] = 'declined')),
                ),
              ],
            )
          else
            SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  state == 'accepted' ? '已同意，现在可以一起聊天了' : '已婉拒',
                  style: uiSans(size: 13, weight: FontWeight.w700, color: state == 'accepted' ? c.sageInk : c.muted, height: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sentPanel(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        _sentCard(context, '陈野', '野', 'sun', '男 · 24 · 杭州 · 今天 19:45', '“今晚想一起慢跑，零基础，会努力跟上。”'),
        const SizedBox(height: 12),
        _sentCard(context, '周姨', '周', 'coral', '女 · 58 · 杭州 · 昨天', '“看到你也喜欢逛早市，周六可以一起慢慢走。”'),
        const SizedBox(height: 16),
        Text('对方同意后，就可以自由聊天，不再受陌生人消息额度限制。', textAlign: TextAlign.center, style: uiSans(size: 12, color: c.muted, height: 1.65)),
      ],
    );
  }

  Widget _sentCard(BuildContext context, String name, String avatar, String tone, String sub, String msg) {
    final c = context.c;
    final state = _sent[name] ?? '';
    String statusText = state == 'accepted' ? '已同意' : state == 'declined' ? '已婉拒' : state == 'withdrawn' ? '已撤回' : '等待回应';
    UniTagKind kind = state == 'accepted' ? UniTagKind.sage : state == 'waiting' || state.isEmpty ? UniTagKind.sun : UniTagKind.neutral;
    return UniCard(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(avatar, tone: tone, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                    const SizedBox(height: 2),
                    Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              UniTag(statusText, kind: kind),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
            child: Text(msg, style: uiSans(size: 14, color: c.ink, height: 1.7)),
          ),
          const SizedBox(height: 11),
          if (state == 'accepted')
            UniButton(
              '去聊天',
              kind: UniButtonKind.soft,
              small: true,
              block: true,
              onTap: () => showUniToast(context, '和$name的聊天会在下一批展开。'),
            )
          else if (state.isEmpty)
            UniButton(
              '撤回申请',
              kind: UniButtonKind.secondary,
              small: true,
              block: true,
              onTap: () => setState(() => _sent[name] = 'withdrawn'),
            )
          else
            SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('申请已撤回', style: uiSans(size: 13, color: c.muted, height: 1.5)),
              ),
            ),
        ],
      ),
    );
  }
}
