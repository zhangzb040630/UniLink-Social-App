import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/post/models/post_models.dart';
import '../features/post/providers/post_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key});
  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  final _scroll = ScrollController();

  int? _postId;
  bool _initialized = false;
  PostDetailModel? _post;
  List<CommentModel> _comments = const [];
  final Map<int, List<ReplyModel>> _expandedReplies = {};
  final Set<int> _expandingIds = {};
  int _commentPage = 1;
  int _commentTotal = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _sending = false;
  bool _likeBusy = false;
  bool _favBusy = false;
  String? _error;

  int? _replyRootId;
  int? _replyToUserId;
  String? _replyToNickname;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is PostDetailArgs) {
        _postId = args.postId;
      }
      _loadAll();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool reloadExpanded = false}) async {
    final postId = _postId;
    if (postId == null) {
      setState(() {
        _error = '未指定要查看的动态。';
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = _post == null;
      _error = null;
      _commentPage = 1;
    });

    try {
      final repo = ref.read(postRepositoryProvider);
      final detailFut = repo.getDetail(postId);
      final commentsFut = repo.listComments(postId, page: 1, pageSize: 20);
      final detail = await detailFut;
      final commentsPage = await commentsFut;

      if (reloadExpanded && _expandedReplies.isNotEmpty) {
        final keys = _expandedReplies.keys.toList();
        for (final rootId in keys) {
          try {
            final replies = await repo.listReplies(postId, rootId, page: 1, pageSize: 50);
            _expandedReplies[rootId] = replies.list;
          } catch (_) {
            // 忽略单个楼层刷新失败
          }
        }
      } else if (!reloadExpanded) {
        _expandedReplies.clear();
      }

      if (!mounted) return;
      setState(() {
        _post = detail;
        _comments = commentsPage.list;
        _commentTotal = commentsPage.total;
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
        _error = '加载动态详情失败，请重试。';
        _loading = false;
      });
    }
  }

  Future<void> _loadMoreComments() async {
    final postId = _postId;
    if (postId == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    final nextPage = _commentPage + 1;
    try {
      final page = await ref.read(postRepositoryProvider).listComments(postId, page: nextPage, pageSize: 20);
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, ...page.list];
        _commentPage = nextPage;
        _commentTotal = page.total;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showUniToast(context, '加载更多评论失败。');
    }
  }

  Future<void> _expandReplies(int rootId) async {
    final postId = _postId;
    if (postId == null || _expandingIds.contains(rootId)) return;
    setState(() => _expandingIds.add(rootId));
    try {
      final page = await ref.read(postRepositoryProvider).listReplies(postId, rootId, page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _expandedReplies[rootId] = page.list;
        _expandingIds.remove(rootId);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _expandingIds.remove(rootId));
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _expandingIds.remove(rootId));
      showUniToast(context, '加载回复失败，请重试。');
    }
  }

  Future<void> _toggleLike() async {
    final post = _post;
    if (post == null || _likeBusy) return;
    _likeBusy = true;
    try {
      final repo = ref.read(postRepositoryProvider);
      final res = post.liked ? await repo.unlikePost(post.id) : await repo.likePost(post.id);
      if (!mounted) return;
      setState(() => _post = post.copyWith(liked: res.liked, likeCount: res.likeCount));
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _likeBusy = false;
    }
  }

  Future<void> _toggleFavorite() async {
    final post = _post;
    if (post == null || _favBusy) return;
    _favBusy = true;
    try {
      final repo = ref.read(postRepositoryProvider);
      final res = post.favorited ? await repo.unfavoritePost(post.id) : await repo.favoritePost(post.id);
      if (!mounted) return;
      setState(() => _post = post.copyWith(favorited: res.favorited, favoriteCount: res.favoriteCount));
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _favBusy = false;
    }
  }

  void _startReply({required int rootId, required int userId, required String nickname}) {
    setState(() {
      _replyRootId = rootId;
      _replyToUserId = userId;
      _replyToNickname = nickname;
    });
    _inputFocus.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyRootId = null;
      _replyToUserId = null;
      _replyToNickname = null;
    });
  }

  Future<void> _send() async {
    final postId = _postId;
    final text = _input.text.trim();
    if (postId == null || text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final rootId = _replyRootId;
      await ref.read(postRepositoryProvider).createComment(
            postId,
            content: text,
            rootId: rootId,
            replyToUserId: _replyToUserId,
          );
      if (!mounted) return;
      _input.clear();
      _cancelReply();
      _inputFocus.unfocus();
      setState(() => _sending = false);
      showUniToast(context, rootId == null ? '评论已发出。' : '回复已发出。');
      await _loadAll(reloadExpanded: true);
      if (rootId != null) {
        await _expandReplies(rootId);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      showUniToast(context, '发送失败，请重试。');
    }
  }

  void _confirmDeletePost(PostDetailModel post) {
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
                child: UniButton(
                  '确认删除',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(postRepositoryProvider).deletePost(post.id);
                      if (!mounted) return;
                      showUniToast(context, '动态已删除。');
                      Navigator.of(context).pop(true);
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDeleteComment(int commentId) {
    final postId = _postId;
    if (postId == null) return;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '删除这条评论？',
            subtitle: '删除后将不可恢复。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认删除',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(postRepositoryProvider).deleteComment(postId, commentId);
                      if (!mounted) return;
                      showUniToast(context, '评论已删除。');
                      await _loadAll(reloadExpanded: true);
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openPostMore(PostDetailModel post) {
    final c = context.c;
    final snippet = post.content.trim().isNotEmpty
        ? (post.content.trim().length > 36 ? '${post.content.trim().substring(0, 36)}…' : post.content.trim())
        : '图片动态（${post.images.length} 张）';

    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '更多操作',
            onClose: () => Navigator.of(context).pop(),
          ),
          UniListCard(
            children: [
              if (post.isAuthor)
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('trash-outline', size: 20, color: c.coralInk)),
                  title: '删除动态',
                  titleColor: c.coralInk,
                  subtitle: '删除后其他人将无法再看到',
                  onTap: () {
                    Navigator.of(context).pop();
                    _confirmDeletePost(post);
                  },
                )
              else
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('flag-outline', size: 20, color: c.muted)),
                  title: '举报这条动态',
                  subtitle: '广告、骚扰或其他不合适的内容',
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamed(
                      '/report',
                      arguments: ReportArgs(
                        targetType: 'POST',
                        targetId: post.id,
                        targetName: post.author.nickname,
                        targetSub: snippet,
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          UniButton('取消', kind: UniButtonKind.secondary, block: true, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  void _reportComment({required int id, required String authorName, required String content}) {
    final snippet = content.trim().length > 36 ? '${content.trim().substring(0, 36)}…' : content.trim();
    Navigator.of(context).pushNamed(
      '/report',
      arguments: ReportArgs(
        targetType: 'COMMENT',
        targetId: id,
        targetName: authorName,
        targetSub: snippet,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final post = _post;
    final hasText = _input.text.trim().isNotEmpty;

    return UniScaffold(
      bottom: post == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 7),
              decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyToNickname != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 4, right: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '正在回复 @$_replyToNickname',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _cancelReply,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              child: Text('取消', style: uiSans(size: 12, color: c.muted)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: UniTextField(
                            controller: _input,
                            focusNode: _inputFocus,
                            hint: _replyToNickname != null ? '回复 @$_replyToNickname…' : '说点什么…',
                            maxLength: 300,
                            borderRadius: 24,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: (hasText && !_sending) ? _send : null,
                        child: Opacity(
                          opacity: (hasText && !_sending) ? 1 : 0.5,
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                              boxShadow: c.buttonEdge,
                            ),
                            child: _sending
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.primaryInk),
                                  )
                                : AppIcon('send-outline', size: 22, color: c.primaryInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: () => _loadAll(reloadExpanded: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(title: '动态详情', onBack: () => Navigator.of(context).maybePop()),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null || post == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error ?? '动态不存在或已不可见。', style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 12),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: () => _loadAll()),
                      ],
                    ),
                  ),
                )
              else ...[
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pushNamed(
                        '/profile',
                        arguments: ProfileArgs(post.author.id),
                      ),
                      child: Avatar(
                        avatarInitial(post.author.nickname),
                        tone: avatarToneForId(post.author.id),
                        size: 44,
                        imageUrl: post.author.avatarUrl,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pushNamed(
                          '/profile',
                          arguments: ProfileArgs(post.author.id),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.author.nickname,
                              style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45),
                            ),
                            Text(
                              '${formatRelativeTime(post.createdAt)} · ${post.visibilityLabel}${post.expired ? ' · 已过期' : ''}',
                              style: uiSans(size: 12, color: c.muted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconCircleButton('dots-outline', onTap: () => _openPostMore(post)),
                  ],
                ),
                if (post.expired) ...[
                  const SizedBox(height: 12),
                  const NoticeBox(
                    icon: 'clock-outline',
                    kind: UniTagKind.coral,
                    child: Text('这条动态已过期，现在仅你自己可见。'),
                  ),
                ],
                if (post.content.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(post.content, style: uiSans(size: 16, color: c.ink, height: 1.78)),
                ],
                if (post.images.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  PostMediaGrid(
                    imageUrls: post.images,
                    singleHeight: 220,
                    onImageTap: (idx) => Navigator.of(context).pushNamed(
                      '/image-viewer',
                      arguments: ImageViewerArgs(imageUrls: post.images, initialIndex: idx),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    IconAction(
                      post.liked ? 'heart-filled' : 'heart-outline',
                      '${post.likeCount}',
                      active: post.liked,
                      activeColor: c.coral,
                      onTap: _toggleLike,
                    ),
                    IconAction('message-outline', '${post.commentCount}'),
                    const Spacer(),
                    IconAction(
                      post.favorited ? 'bookmark-filled' : 'bookmark-outline',
                      '${post.favoriteCount}',
                      active: post.favorited,
                      activeColor: c.primarySoftInk,
                      onTap: _toggleFavorite,
                    ),
                  ],
                ),
                SectionTitle(
                  '评论',
                  trailing: Text('${post.commentCount} 条回应', style: uiSans(size: 13, color: c.muted, height: 1.5)),
                ),
                if (_comments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.lineStrong),
                    ),
                    child: Text(
                      '还没有评论，来说第一句吧。',
                      textAlign: TextAlign.center,
                      style: uiSans(size: 13, color: c.muted),
                    ),
                  )
                else ...[
                  for (var i = 0; i < _comments.length; i++) ...[
                    if (i > 0) const SizedBox(height: 16),
                    _commentItem(context, _comments[i]),
                  ],
                  if (_comments.length < _commentTotal) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: UniButton(
                        _loadingMore ? '加载中…' : '加载更多评论（${_comments.length} / $_commentTotal）',
                        kind: UniButtonKind.secondary,
                        small: true,
                        disabled: _loadingMore,
                        onTap: _loadMoreComments,
                      ),
                    ),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _commentItem(BuildContext context, CommentModel cm) {
    final c = context.c;
    final replies = _expandedReplies[cm.id] ?? cm.topReplies;
    final canExpand = !_expandedReplies.containsKey(cm.id) && cm.replyCount > cm.topReplies.length;
    final expanding = _expandingIds.contains(cm.id);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(cm.author.id)),
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Avatar(
              avatarInitial(cm.author.nickname),
              tone: avatarToneForId(cm.author.id),
              size: 32,
              imageUrl: cm.author.avatarUrl,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      cm.author.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatRelativeTime(cm.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
              const SizedBox(height: 4),
              Text(cm.content, style: uiSans(size: 14, color: c.ink2, height: 1.7)),
              Row(
                children: [
                  _commentAction(
                    label: '回复',
                    color: c.primarySoftInk,
                    onTap: () => _startReply(
                      rootId: cm.id,
                      userId: cm.author.id,
                      nickname: cm.author.nickname,
                    ),
                  ),
                  if (cm.canDelete)
                    _commentAction(
                      label: '删除',
                      color: c.coralInk,
                      onTap: () => _confirmDeleteComment(cm.id),
                    )
                  else
                    _commentAction(
                      label: '举报',
                      color: c.muted,
                      onTap: () => _reportComment(
                        id: cm.id,
                        authorName: cm.author.nickname,
                        content: cm.content,
                      ),
                    ),
                ],
              ),
              if (replies.isNotEmpty || canExpand)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    border: Border(left: BorderSide(color: c.sun, width: 2)),
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in replies)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(r.author.id)),
                                child: Avatar(
                                  avatarInitial(r.author.nickname),
                                  tone: avatarToneForId(r.author.id),
                                  size: 26,
                                  imageUrl: r.author.avatarUrl,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          r.author.nickname,
                                          style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5),
                                        ),
                                        Text(
                                          '${r.replyToNickname != null ? '回复 ${r.replyToNickname} · ' : ''}${formatRelativeTime(r.createdAt)}',
                                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(r.content, style: uiSans(size: 13, color: c.ink2, height: 1.68)),
                                    Row(
                                      children: [
                                        _commentAction(
                                          label: '回复',
                                          color: c.primarySoftInk,
                                          onTap: () => _startReply(
                                            rootId: cm.id,
                                            userId: r.author.id,
                                            nickname: r.author.nickname,
                                          ),
                                        ),
                                        if (r.canDelete)
                                          _commentAction(
                                            label: '删除',
                                            color: c.coralInk,
                                            onTap: () => _confirmDeleteComment(r.id),
                                          )
                                        else
                                          _commentAction(
                                            label: '举报',
                                            color: c.muted,
                                            onTap: () => _reportComment(
                                              id: r.id,
                                              authorName: r.author.nickname,
                                              content: r.content,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (canExpand)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: expanding ? null : () => _expandReplies(cm.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              expanding ? '正在加载回复…' : '展开全部 ${cm.replyCount} 条回复',
                              style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _commentAction({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Text(label, style: uiSans(size: 12, weight: FontWeight.w600, color: color, height: 1.4)),
        ),
      ),
    );
  }
}
