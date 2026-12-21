import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  int _tab = 0;
  final Set<String> _sent = {};

  final _users = [
    ('陈野', '野', 'sun', '男 · 24 · 杭州 · 自由摄影师', '白天拍人，晚上跑步。周末常带队 Citywalk，也乐意教新手拍照。', '摄影 · 夜跑 · 零基础友好', '1 个共同标签', '去看看他'),
    ('周姨', '周', 'coral', '女 · 58 · 杭州 · 退休 · 喜欢慢慢逛', '喜欢逛早市、拍花和慢慢散步。手机摄影课刚入门，欢迎一起交流。', '手机摄影 · 逛早市 · 周末散步', '同城 · 喜欢摄影', '去看看她'),
  ];
  final _teams = [
    ('run', '跑', '今晚西湖夜跑 · 5km', '今天 19:00 · 西湖断桥 · 陈野带队', '招募中', false),
    ('market', '市', '周六早市慢逛队', '周六 09:00 · 大马弄口 · 慢慢走、不赶时间', '招募中', false),
    ('photo', '拍', '手机摄影：拍下你的周末', '上周日 15:00 · 运河广场 · 阿哲带队', '已结束', true),
  ];
  final _tags = [
    ('摄影', '23 位用户 · 12 支相关队伍'),
    ('夜跑', '18 位用户 · 5 支相关队伍'),
    ('逛早市', '9 位用户 · 2 支相关队伍'),
  ];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  bool _hit(String haystack) => _q.text.trim().isEmpty || haystack.contains(_q.text.trim());

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 12),
              child: Row(
                children: [
                  IconCircleButton('arrow-left-outline', onTap: () => Navigator.of(context).pushReplacementNamed('/plaza')),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: UniTextField(
                        controller: _q,
                        hint: '搜用户、队伍或标签',
                        prefixIcon: 'search-outline',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('试试', style: uiSans(size: 13, color: c.muted, height: 1.5)),
                for (final word in ['摄影', '夜跑', '早市', '周末'])
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() {
                      _q.text = word;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                      child: Text(word, style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedTabs(
              labels: const ['用户', '队伍', '标签'],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 12),
            if (_tab == 0) _userPanel(context) else if (_tab == 1) _teamPanel(context) else _tagPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _userPanel(BuildContext context) {
    final c = context.c;
    final list = _users.where((u) => _hit('${u.$1} ${u.$4} ${u.$6} ${u.$5}')).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('先认识人：可以从名字、学校或标签里找。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        if (list.isEmpty) ...[
          const SizedBox(height: 18),
          Text('没有找到相关用户，换个词试试。', style: uiSans(size: 13, color: c.muted, height: 1.6)),
        ],
        for (final u in list) ...[
          const SizedBox(height: 12),
          UniCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Avatar(u.$2, tone: u.$3, size: 64),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.$1, style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.3, letterSpacing: -0.44)),
                          const SizedBox(height: 3),
                          Text(u.$4, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    UniButton(
                      _sent.contains(u.$1) ? '申请中' : '加个好友',
                      small: true,
                      kind: _sent.contains(u.$1) ? UniButtonKind.soft : UniButtonKind.primary,
                      disabled: _sent.contains(u.$1),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      onTap: () => showFriendRequestSheet(context, u.$1, hint: '比如：看到你也喜欢摄影，周末一起去运河边走走？', onSent: () => setState(() => _sent.add(u.$1))),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(u.$5, style: uiSans(size: 14, color: c.ink2, height: 1.7)),
                const SizedBox(height: 8),
                Text(u.$6, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(child: Text(u.$7, style: uiSans(size: 12, color: c.muted, height: 1.5))),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        if (u.$1 == '陈野') Navigator.of(context).pushNamed('/profile');
                        else showUniToast(context, '周姨的主页会在完整版本里展开。');
                      },
                      child: SizedBox(
                        height: 44,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(u.$8, style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                            AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _teamPanel(BuildContext context) {
    final c = context.c;
    final list = _teams.where((t) => _hit('${t.$3} ${t.$4}')).toList();
    if (list.isEmpty) return Text('没有找到相关队伍，换个词试试。', style: uiSans(size: 13, color: c.muted, height: 1.6));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('找一件想一起做的事。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        const SizedBox(height: 12),
        UniListCard(
          children: [
            for (final t in list)
              InkWell(
                onTap: () {
                  if (t.$3.contains('西湖')) Navigator.of(context).pushNamed('/team-detail');
                  else if (t.$6) showUniToast(context, '这支摄影小队已经结束，去看看其他正在招募的局吧。');
                  else showUniToast(context, '早市队详情会在完整版本里展开。');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      _TeamThumb(t.$1, t.$2, ended: t.$6),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.$3, style: uiSans(size: 16, weight: FontWeight.w600, color: t.$6 ? c.muted : c.ink, height: 1.45)),
                            const SizedBox(height: 2),
                            Text(t.$4, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(t.$5, style: uiSans(size: 12, weight: FontWeight.w600, color: t.$6 ? c.muted : c.sageInk, height: 1.5)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _tagPanel(BuildContext context) {
    final c = context.c;
    final list = _tags.where((t) => _hit(t.$1)).toList();
    if (list.isEmpty) return Text('没有找到相关标签，换个词试试。', style: uiSans(size: 13, color: c.muted, height: 1.6));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('从一个标签出发，看看谁和你有同样的兴趣。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        const SizedBox(height: 12),
        UniListCard(
          children: [
            for (final t in list)
              InkWell(
                onTap: () {
                  if (t.$1 == '摄影') Navigator.of(context).pushNamed('/tag-users');
                  else showUniToast(context, '「#${t.$1}」下的用户列表会在完整版本里展开。');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(13)),
                        child: Text('#', style: uiSans(size: 20, weight: FontWeight.w700, color: c.primarySoftInk, height: 1)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.$1, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                            const SizedBox(height: 2),
                            Text(t.$2, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                          ],
                        ),
                      ),
                      AppIcon('chevron-right-outline', size: 20, color: c.muted),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TeamThumb extends StatelessWidget {
  final String kind, label;
  final bool ended;
  const _TeamThumb(this.kind, this.label, {this.ended = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final colors = kind == 'market'
        ? const [Color(0xFF2F5D50), Color(0xFFD4A14F)]
        : kind == 'photo'
            ? const [Color(0xFF5C5D84), Color(0xFFC18E78)]
            : const [Color(0xFF223F9B), Color(0xFF4F78F0)];
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ended ? c.surface3 : null,
        gradient: ended ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(label, style: uiSerif(size: 18, weight: FontWeight.w800, color: ended ? c.muted : const Color(0xFFFFF9ED), height: 1)),
    );
  }
}
