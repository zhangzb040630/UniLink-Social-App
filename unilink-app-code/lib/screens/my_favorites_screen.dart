import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/post/models/post_models.dart';
import '../features/post/providers/post_providers.dart';
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/collection_widgets.dart';
import '../widgets/common.dart';

class MyFavoritesScreen extends ConsumerStatefulWidget {
  const MyFavoritesScreen({super.key});
  @override
  ConsumerState<MyFavoritesScreen> createState() => _MyFavoritesScreenState();
}

class _MyFavoritesScreenState extends ConsumerState<MyFavoritesScreen> {
  int _tab = 0;
  List<PostCardModel> _posts = const [];
  List<TeamCardModel> _teams = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ref.read(postRepositoryProvider).listFavoritedPosts(page: 1, pageSize: 50),
        ref.read(teamRepositoryProvider).listFavoritedTeams(page: 1, pageSize: 50),
      ]);
      if (!mounted) return;
      setState(() {
        _posts = (results[0] as dynamic).list as List<PostCardModel>;
        _teams = (results[1] as dynamic).list as List<TeamCardModel>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '加载收藏列表失败，请重试。';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(title: '我的收藏', onBack: () => Navigator.of(context).maybePop()),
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
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 42),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Center(
                  child: Column(
                    children: [
                      Text(_error!, style: uiSans(size: 13, color: c.danger)),
                      const SizedBox(height: 10),
                      UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: _load),
                    ],
                  ),
                )
              else if (_tab == 0)
                _postPanel(context)
              else
                _teamPanel(context),
            ],
          ),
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
            avatar: avatarInitial(_posts[i].author.nickname),
            tone: avatarToneForId(_posts[i].author.id),
            avatarUrl: _posts[i].author.avatarUrl,
            name: _posts[i].author.nickname,
            sub: '${formatRelativeTime(_posts[i].createdAt)} · 动态',
            source: _posts[i].images.isNotEmpty ? '${_posts[i].images.length} 张照片' : '${_posts[i].favoriteCount} 收藏 · ${_posts[i].commentCount} 评论',
            text: _posts[i].content.isNotEmpty ? _posts[i].content : '[纯图片动态]',
            removeLabel: '已收藏',
            removeIcon: 'bookmark-filled',
            savedStyle: true,
            onRemove: () async {
              final post = _posts[i];
              try {
                await ref.read(postRepositoryProvider).unfavoritePost(post.id);
                if (!mounted) return;
                setState(() => _posts = _posts.where((p) => p.id != post.id).toList());
                showUniToast(context, '已取消收藏。');
              } on ApiException catch (e) {
                if (mounted) showUniToast(context, e.message);
              }
            },
            onOpen: () async {
              await Navigator.of(context).pushNamed('/post-detail', arguments: PostDetailArgs(_posts[i].id));
              if (mounted) _load();
            },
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
            thumb: avatarInitial(_teams[i].title),
            kind: _teams[i].kindForThumb,
            title: _teams[i].title,
            meta: _teams[i].metaSummary,
            tags: [
              UniTag(_teams[i].ended ? '已结束' : (_teams[i].isFull ? '已满员' : '招募中'),
                  kind: _teams[i].ended ? UniTagKind.neutral : UniTagKind.sun),
              UniTag(_teams[i].joinTypeLabel, kind: UniTagKind.neutral),
            ],
            trailing: SavedRemove(
              label: '已收藏',
              icon: 'bookmark-filled',
              savedStyle: true,
              onTap: () async {
                final team = _teams[i];
                try {
                  await ref.read(teamRepositoryProvider).unfavoriteTeam(team.id);
                  if (!mounted) return;
                  setState(() => _teams = _teams.where((t) => t.id != team.id).toList());
                  showUniToast(context, '已取消收藏${team.title}。');
                } on ApiException catch (e) {
                  if (mounted) showUniToast(context, e.message);
                }
              },
            ),
            onTap: () async {
              await Navigator.of(context).pushNamed('/team-detail', arguments: TeamDetailArgs(_teams[i].id));
              if (mounted) _load();
            },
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
          UniButton(action, kind: UniButtonKind.secondary, small: true, onTap: () => Navigator.of(context).pushReplacementNamed(route)),
        ],
      ),
    );
  }
}
