import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class _Rec {
  final String name, avatar, tone, meta, interests, reason, match;
  final String chatRoute;
  const _Rec(this.name, this.avatar, this.tone, this.meta, this.interests, this.reason, this.match, {this.chatRoute = ''});
}

class RecommendScreen extends StatefulWidget {
  const RecommendScreen({super.key});
  @override
  State<RecommendScreen> createState() => _RecommendScreenState();
}

class _RecommendScreenState extends State<RecommendScreen> {
  static const _base = [
    _Rec(
      '陈野', '野', 'sun', '男 · 24 · 杭州 · 自由摄影师', '夜跑 · 摄影 · 零基础友好',
      '你们都在找 *夜跑搭子*，也都写了「*零基础友好*」。今晚西湖边 5 公里慢跑，刚好一起。',
      '· 2 个同频标签',
      chatRoute: '/chat',
    ),
    _Rec(
      '周姨', '周', 'coral', '女 · 58 · 杭州 · 退休 · 喜欢慢慢逛', '逛早市 · 手机摄影 · 周末散步',
      '你们都选了 *「摄影」*，也喜欢 *慢慢走*。她的早市小分队还写了「零基础也欢迎」。',
      '· 2 个同频标签',
    ),
  ];
  static const _fresh = [
    _Rec(
      '阿禾', '禾', 'sage', '女 · 25 · 杭州 · 电商运营', 'Citywalk · 羽毛球 · 周末散步',
      '你们都想在周末出去走走，也都写了「*零基础友好*」。她新组的 Citywalk 小局，刚好可以一起。',
      '· 2 个同频标签',
    ),
    _Rec(
      '老程', '程', 'sun', '男 · 60 · 杭州 · 退休', '手机摄影 · 逛早市 · 太极入门',
      '你们都爱拍照，也都愿意把脚步放慢。他的早市散步写着「*欢迎新朋友*」，可以慢慢聊。',
      '· 2 个同频标签',
    ),
  ];
  final List<_Rec> _recs = [..._base];
  int _freshIndex = 0;

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 720));
    if (!mounted) return;
    setState(() {
      _recs.insert(0, _fresh[_freshIndex % _fresh.length]);
      _freshIndex++;
    });
    showUniToast(context, '换了一位新推荐，慢慢看。');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'recommend',
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(kicker: '为你推荐 · 慢慢认识', title: '可能和你同频的人'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    const Avatar('野', tone: 'sun', size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('你的同频线索', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                          const SizedBox(height: 1),
                          Text('夜跑 · 摄影 · 零基础友好', style: uiSans(size: 13, color: c.ink2, height: 1.55)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const UniTag('3 个标签', kind: UniTagKind.sun),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                  children: [
                    Expanded(
                      child: Text('今天先给你挑的人', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                    ),
                    Text('${_recs.length} 位', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
                ),
              ),
            for (var i = 0; i < _recs.length; i++) ...[
              // .pr-list gap:24px：首卡上方 10px（列表内边距），后续卡片之间 24px
              SizedBox(height: i == 0 ? 10 : 24),
              _card(context, _recs[i], i),
            ],
              const SizedBox(height: 18),
              Center(
                child: Text.rich(
                  TextSpan(
                    style: uiSans(size: 12, color: c.muted, height: 1.7),
                    children: [
                      const TextSpan(text: '暂时推荐到这里，'),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pushNamed('/plaza'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text('去广场自己逛逛', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.7)),
                          ),
                        ),
                      ),
                      const TextSpan(text: '。\n推荐只会看标签是否合拍，不替你做决定。'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextSpan _reasonSpan(BuildContext context, String s) {
    final c = context.c;
    final base = uiSans(size: 16, color: c.ink, height: 1.65, letterSpacing: -0.4);
    final bold = uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.65, letterSpacing: -0.4);
    final parts = s.split('*');
    return TextSpan(
      style: base,
      children: [
        for (var i = 0; i < parts.length; i++)
          TextSpan(text: parts[i], style: i.isOdd ? bold : base),
      ],
    );
  }

  Widget _card(BuildContext context, _Rec r, int index) {
    final c = context.c;
    return StickyCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      variant: index,
      tapeWidth: 56,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(r.avatar, tone: r.tone, size: 56),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: uiSerif(
                        size: 22,
                        weight: FontWeight.w800,
                        color: c.ink,
                        height: 1.3,
                        letterSpacing: -0.44,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(r.meta, style: uiSans(size: 12, color: c.ink2, height: 1.55)),
                    const SizedBox(height: 6),
                    Text(r.interests, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon('bulb-outline', size: 17, color: c.ink),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.45),
                          children: [
                            const TextSpan(text: '为什么推荐给你 '),
                            TextSpan(text: r.match, style: uiSans(size: 12, color: c.muted, height: 1.45)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text.rich(_reasonSpan(context, r.reason)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 72,
                child: SizedBox(
                  height: 46,
                  child: UniButton(
                    '先私聊',
                    kind: UniButtonKind.ghost,
                    small: true,
                    block: true,
                    onTap: () {
                      if (r.chatRoute.isNotEmpty) Navigator.of(context).pushNamed(r.chatRoute);
                      else showUniToast(context, '与${r.name}的聊天会在完整版本里展开。');
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 100,
                child: SizedBox(
                  height: 46,
                  child: UniButton(
                    '加个好友',
                    icon: 'user-plus-outline',
                    small: true,
                    block: true,
                    onTap: () {
                      showUniToast(context, '好友申请已发给${r.name}。');
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
