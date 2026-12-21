import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/collection_widgets.dart';

class MyFavoritesScreen extends StatefulWidget {
  const MyFavoritesScreen({super.key});
  @override
  State<MyFavoritesScreen> createState() => _MyFavoritesScreenState();
}

class _MyFavoritesScreenState extends State<MyFavoritesScreen> {
  int _tab = 0;
  final List<(String, String, String, String, String)> _posts = [
    ('周姨', '周', 'coral', '2 小时前 · 动态', '早市买到了很甜的番茄，顺便拍了几张摊位的颜色。周六早市小分队还差 2 个人，慢慢走，不赶时间。'),
    ('阿哲', '哲', 'indigo', '昨天 18:40 · 动态', '周日下午的运河边，光线刚好。有人想一起走走、顺便互拍几张吗？我带了相机，也可以教你。'),
  ];
  final List<(String, String, String, String, List<(String, UniTagKind)>)> _teams = [
    ('市', 'market', '周六早市慢逛队', '周六 09:00 · 大马弄口 · 周姨带队', [('招募中', UniTagKind.sun), ('答个小题', UniTagKind.coral)]),
    ('散', 'walk', '晨间散步小队', '周六 07:30 · 河滨公园 3 号门', [('我加入的', UniTagKind.sage), ('慢慢走', UniTagKind.neutral)]),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '我的收藏', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text('你收好的动态和队伍，都在这里。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            SegmentedTabs(
              labels: const ['收藏的动态', '收藏的队伍'],
              counts: [_posts.length, _teams.length],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 16),
            if (_tab == 0) _postPanel(context) else _teamPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _postPanel(BuildContext context) {
    if (_posts.isEmpty) {
      return _empty(context, 'bookmark-outline', '还没有收藏的动态', '把想回头再看一眼的内容，放到这里。', '去广场逛逛', '/plaza');
    }
    return Column(
      children: [
        for (var i = 0; i < _posts.length; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          SavedPostCard(
            avatar: _posts[i].$2,
            tone: _posts[i].$3,
            name: _posts[i].$1,
            sub: _posts[i].$4,
            source: '3 张照片',
            text: _posts[i].$5,
            removeLabel: '已收藏',
            removeIcon: 'bookmark-filled',
            savedStyle: true,
            onRemove: () {
              final name = _posts[i].$1;
              setState(() => _posts.removeAt(i));
              showUniToast(context, '已取消收藏$name的动态。');
            },
            onOpen: () => Navigator.of(context).pushNamed('/post-detail'),
          ),
        ],
      ],
    );
  }

  Widget _teamPanel(BuildContext context) {
    if (_teams.isEmpty) {
      return _empty(context, 'users-outline', '还没有收藏的队伍', '看到想参加的活动，就先收在这里。', '去看队伍', '/teams');
    }
    return Column(
      children: [
        for (var i = 0; i < _teams.length; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          SavedTeamCard(
            thumb: _teams[i].$1,
            kind: _teams[i].$2,
            title: _teams[i].$3,
            meta: _teams[i].$4,
            tags: [for (final t in _teams[i].$5) UniTag(t.$1, kind: t.$2)],
            trailing: SavedRemove(
              label: '已收藏',
              icon: 'bookmark-filled',
              savedStyle: true,
              onTap: () {
                final name = _teams[i].$3;
                setState(() => _teams.removeAt(i));
                showUniToast(context, '已取消收藏$name。');
              },
            ),
            onTap: () => Navigator.of(context).pushNamed('/team-detail'),
          ),
        ],
      ],
    );
  }

  Widget _empty(BuildContext context, String icon, String title, String desc, String action, String route) {
    final c = context.c;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: c.lineStrong)),
      child: Column(
        children: [
          AppIcon(icon, size: 34, color: c.muted),
          const SizedBox(height: 6),
          Text(title, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.7)),
          const SizedBox(height: 2),
          Text(desc, textAlign: TextAlign.center, style: uiSans(size: 14, color: c.muted, height: 1.7)),
          const SizedBox(height: 8),
          UniButton(action, kind: UniButtonKind.secondary, small: true, onTap: () => Navigator.of(context).pushNamed(route)),
        ],
      ),
    );
  }
}
