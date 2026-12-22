import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/post/models/post_models.dart';
import '../features/post/providers/post_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MyPostsScreen extends ConsumerStatefulWidget {
  const MyPostsScreen({super.key});
  @override
  ConsumerState<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends ConsumerState<MyPostsScreen> {
  List<PostCardModel> _posts = const [];
  int _total = 0;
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
      final page = await ref.read(postRepositoryProvider).listMyPosts(page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _posts = page.list;
        _total = page.total;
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
        _error = '加载动态失败，请重试。';
        _loading = false;
      });
    }
  }

  void _confirmDelete(PostCardModel post) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '删除这条动态？',
            subtitle: '删除后其他人将无法再看到这条动态。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('确认删除', kind: UniButtonKind.danger, onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    await ref.read(postRepositoryProvider).deletePost(post.id);
                    if (!mounted) return;
                    setState(() {
                      _posts = _posts.where((p) => p.id != post.id).toList();
                      _total = (_total - 1).clamp(0, 1 << 30);
                    });
                    showUniToast(context, '动态已删除。');
                  } on ApiException catch (e) {
                    if (mounted) showUniToast(context, e.message);
                  }
                }),
              ),
            ],
          ),
        ],
      ),
    );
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
              TopNav(title: '我的动态', onBack: () => Navigator.of(context).maybePop()),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text('共 $_total 条动态，记录着最近的你。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
              ),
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
              else if (_posts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Column(
                    children: [
                      AppIcon('pencil-outline', size: 32, color: c.muted),
                      const SizedBox(height: 8),
                      Text('还没有发过动态', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink)),
                      const SizedBox(height: 4),
                      Text('把此刻想说的话发出来，同频的人会看到。', style: uiSans(size: 13, color: c.muted)),
                      const SizedBox(height: 12),
                      UniButton('去发布', kind: UniButtonKind.soft, small: true, onTap: () async {
                        await Navigator.of(context).pushNamed('/publish');
                        if (mounted) _load();
                      }),
                    ],
                  ),
                )
              else ...[
                for (var i = 0; i < _posts.length; i++) ...[
                  if (i > 0) const SizedBox(height: 18),
                  _card(context, _posts[i]),
                ],
                const SizedBox(height: 18),
                Center(child: Text('再往前的动态，都收在时光里了。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, PostCardModel post) {
    final c = context.c;
    final visColor = switch (post.visibility) {
      'PUBLIC' => c.sunSoftInk,
      'FRIENDS' || 'PARTIAL' => c.primarySoftInk,
      _ => c.muted,
    };
    final tags = <(String, Color)>[
      (post.visibilityLabel, visColor),
      if (post.expired) ('已过期', c.coralInk),
    ];
    final body = post.content.isNotEmpty ? post.content : '[纯图片动态 · ${post.images.length} 张]';
    final foot = '${post.likeCount} 赞 · ${post.commentCount} 条评论${post.images.isNotEmpty ? ' · ${post.images.length} 图' : ''}';

    return UniCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final t in tags)
                      Text(t.$1, style: uiSans(size: 12, weight: FontWeight.w600, color: t.$2, height: 1.5)),
                    Text(formatRelativeTime(post.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _confirmDelete(post),
                child: SizedBox(
                  height: 28,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon('trash-outline', size: 17, color: c.muted),
                        const SizedBox(width: 4),
                        Text('删除', style: uiSans(size: 12, color: c.muted, height: 1.4)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(body, style: uiSans(size: 16, color: post.expired ? c.muted : c.ink, height: 1.75)),
          if (post.expired) ...[
            const SizedBox(height: 10),
            Text('已过期 · 现在只有你自己能看到这条动态。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(foot, style: uiSans(size: 12, color: c.muted, height: 1.5))),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  await Navigator.of(context).pushNamed('/post-detail', arguments: PostDetailArgs(post.id));
                  if (mounted) _load();
                },
                child: SizedBox(
                  height: 28,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('查看详情', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                      AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                    ],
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
