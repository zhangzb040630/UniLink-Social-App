import 'dart:async';
import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../api/admin_config.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminPostsScreen extends StatefulWidget {
  const AdminPostsScreen({super.key});
  @override
  State<AdminPostsScreen> createState() => _AdminPostsScreenState();
}

class _AdminPostsScreenState extends State<AdminPostsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<AdminPostItem> _posts = const [];
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await adminStore.api.listPosts(keyword: _search.text, page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _posts = page.list;
        _total = page.total;
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '加载动态列表失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  Future<void> _takedown(AdminPostItem p) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '动态管理 / 下架',
      title: '下架这条动态？',
      sub: '下架后，这条动态会在 App 端立即不可见；后台记录仍保留供核查。',
      confirmLabel: '下架动态',
    );
    if (!ok || !mounted) return;
    try {
      await adminStore.api.deletePost(p.id);
      if (!mounted) return;
      showAdminToast(context, '已下架 ${p.displayId}。');
      await Future.wait([_load(), adminStore.refreshOverview()]);
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    }
  }

  void _showDetail(AdminPostItem p) {
    showAdminDialog<void>(
      context,
      width: 560,
      child: Builder(builder: (ctx) {
        final c = ctx.c;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '动态详情 · ${p.displayId} · ${p.deleted ? '已下架' : '展示中'}',
              title: p.authorDisplay,
              sub: '${p.visibilityLabel} · ${formatAdminTime(p.createdAt)}',
              onClose: () => Navigator.of(ctx).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.content.isEmpty ? '[纯图片动态]' : p.content,
                    style: uiSans(size: 14, color: c.ink, height: 1.75),
                  ),
                  if (p.imageUrls.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final url in p.imageUrls)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              AdminConfig.resolveMediaUrl(url),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 96,
                                height: 96,
                                color: c.surface2,
                                alignment: Alignment.center,
                                child: Text('图片不可用', style: uiSans(size: 12, color: c.muted)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text('点赞 ${p.likeCount} · 评论 ${p.commentCount} · 收藏 ${p.favoriteCount}',
                      style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AdminButton('关闭', kind: AdminButtonKind.secondary, height: 38, onTap: () => Navigator.of(ctx).pop()),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = _posts.map((p) {
      final live = !p.deleted;
      final summary = p.content.isNotEmpty ? p.content : '[图片动态 · ${p.imageUrls.length} 张]';
      return [
        Text(p.displayId, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(avatarChar(p.authorDisplay), tone: avatarToneForId(p.authorId)),
            const SizedBox(width: 9),
            Flexible(child: Text(p.authorDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55))),
          ],
        ),
        Row(
          children: [
            _PostThumb(imageUrl: p.imageUrls.isNotEmpty ? AdminConfig.resolveMediaUrl(p.imageUrls.first) : null),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text('赞 ${p.likeCount} · 评 ${p.commentCount} · 藏 ${p.favoriteCount}', maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        AdminTagChip(p.visibilityLabel, tone: p.visibility == 'PUBLIC' ? 'sage' : p.visibility == 'FRIENDS' ? 'blue' : 'neutral'),
        AdminStatusPill(live ? '展示中' : '已下架', tone: live ? 'ok' : 'neutral'),
        Text(formatAdminShortTime(p.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => _showDetail(p)),
            if (live) ...[
              const SizedBox(width: 6),
              AdminButton('下架', kind: AdminButtonKind.dangerSoft, small: true, onTap: () => _takedown(p)),
            ],
          ],
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/posts',
      crumb: '动态管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHead(
            eyebrow: 'CONTENT · 让分享停在合适的地方',
            title: '动态管理',
            sub: '看看正在被展示的内容，需要时再下架。下架后的动态会在 App 端立即不可见。',
            actions: AdminButton('刷新', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: _load),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(_error!, style: uiSans(size: 13, color: c.danger, height: 1.5)),
            ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      AdminSearchField(controller: _search, hint: '搜作者或内容', onChanged: _onSearchChanged),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            TextSpan(text: '共 $_total 条动态 · 当前显示 '),
                            TextSpan(text: '${_posts.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 条'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                  )
                else
                  AdminTable(
                    columns: const [
                      AdminCol('动态编号', flex: 112),
                      AdminCol('作者', flex: 125),
                      AdminCol('内容摘要', flex: 357),
                      AdminCol('可见性', flex: 107),
                      AdminCol('状态', flex: 121),
                      AdminCol('发布时间', flex: 136),
                      AdminCol('操作', flex: 176, right: true),
                    ],
                    rows: rows,
                    empty: _empty(context, '没有找到相关动态', '换个作者或关键词试试。'),
                  ),
                AdminTableFoot(
                  left: Text('共 $_total 条动态 · 当前显示 ${_posts.length} 条'),
                  right: const Text('默认包含已下架动态以便审计'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostThumb extends StatelessWidget {
  final String? imageUrl;
  const _PostThumb({this.imageUrl});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Image.network(
          imageUrl!,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(c),
        ),
      );
    }
    return _fallback(c);
  }

  Widget _fallback(UniColors c) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(11)),
      child: AdminIcon('photo-outline', size: 18, color: c.sunSoftInk),
    );
  }
}

Widget _empty(BuildContext context, String title, String sub) {
  final c = context.c;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 38),
    child: Column(
      children: [
        Text(title, style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
        Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.7)),
      ],
    ),
  );
}
