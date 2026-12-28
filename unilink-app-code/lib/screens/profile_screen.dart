import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/post/models/post_models.dart';
import '../features/post/providers/post_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/image_cropper_modal.dart';
import '../widgets/post_card.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int? _userId;
  bool _initialized = false;
  UserCardModel? _profile;
  String _relation = 'NONE';
  List<PostCardModel> _posts = const [];
  int _page = 1;
  int _totalPosts = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  final Set<int> _likeBusy = {};
  final Set<int> _favBusy = {};
  bool _uploadingCover = false;
  Uint8List? _localCoverPreviewBytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ProfileArgs) {
        _userId = args.userId;
      } else {
        _userId = ref.read(sessionProvider).user?.id;
      }
      _load(reset: true);
    }
  }

  Future<void> _load({required bool reset}) async {
    final userId = _userId;
    if (userId == null) {
      setState(() {
        _error = '未指定要查看的用户。';
        _loading = false;
      });
      return;
    }

    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      if (_loadingMore) return;
      setState(() => _loadingMore = true);
    }

    final targetPage = reset ? 1 : _page + 1;
    try {
      final home = await ref.read(userRepositoryProvider).getUserHome(userId, page: targetPage);
      if (!mounted) return;
      setState(() {
        _profile = home.profile;
        _relation = home.relation;
        _posts = reset ? home.posts.list : [..._posts, ...home.posts.list];
        _page = targetPage;
        _totalPosts = home.posts.total;
        _loading = false;
        _loadingMore = false;
        if (reset) _localCoverPreviewBytes = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingMore = false;
        });
      } else {
        setState(() => _loadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _error = '加载用户主页失败，请重试。';
          _loading = false;
          _loadingMore = false;
        });
      } else {
        setState(() => _loadingMore = false);
        showUniToast(context, '加载更多动态失败，请重试。');
      }
    }
  }

  void _openFriend(UserCardModel p) {
    showFriendRequestSheet(
      context,
      p.nickname,
      hint: '比如：今晚想一起慢跑，零基础，会努力跟上。',
      onSubmit: (msg) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(p.id, message: msg);
          if (mounted) {
            setState(() => _relation = 'PENDING_SENT');
            showUniToast(context, '好友申请已发给${p.nickname}。');
          }
          return true;
        } on ApiException catch (e) {
          if (mounted) {
            if (e.code == 20001) {
              setState(() => _relation = 'FRIEND');
            } else if (e.code == 20002) {
              setState(() => _relation = 'PENDING_SENT');
            }
            showUniToast(context, e.message);
          }
          return false;
        } catch (_) {
          if (mounted) showUniToast(context, '发送失败，请稍后重试。');
          return false;
        }
      },
    );
  }

  void _openChat(UserCardModel p) {
    Navigator.of(context).pushNamed(
      '/chat',
      arguments: ChatArgs(
        peerUserId: p.id,
        peerName: p.nickname,
        peerAvatarUrl: p.avatarUrl,
        isFriend: _relation == 'FRIEND',
      ),
    );
  }

  void _confirmDeleteFriend(UserCardModel p) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '删除好友 ${p.nickname}？',
            subtitle: '删除后需要重新申请才能恢复好友关系。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(
                child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认删除',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(friendRepositoryProvider).deleteFriend(p.id);
                      if (!mounted) return;
                      showUniToast(context, '已删除好友 ${p.nickname}。');
                      _load(reset: true);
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

  void _confirmBlock(UserCardModel p) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '拉黑 ${p.nickname}？',
            subtitle: '拉黑后彼此将不再出现在广场和推荐里，也无法互发消息。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(
                child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认拉黑',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(friendRepositoryProvider).blockUser(p.id);
                      if (!mounted) return;
                      showUniToast(context, '已拉黑 ${p.nickname}。');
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

  bool _isSelfFor(int? currentUserId) {
    if (_relation == 'SELF') return true;
    final targetId = _profile?.id ?? _userId;
    return currentUserId != null && targetId != null && currentUserId == targetId;
  }

  void _openMore(UserCardModel p) {
    final c = context.c;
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
              if (_relation == 'FRIEND')
                UniListRow(
                  leading: SizedBox(
                    width: 24,
                    height: 28,
                    child: Center(
                      child: Icon(Icons.person_remove_outlined, size: 20, color: c.muted),
                    ),
                  ),
                  title: '删除好友',
                  subtitle: '移除好友关系，不再保留好友列表记录',
                  onTap: () {
                    Navigator.of(context).pop();
                    _confirmDeleteFriend(p);
                  },
                ),
              UniListRow(
                leading: SizedBox(
                  width: 24,
                  height: 28,
                  child: Center(child: AppIcon('flag-outline', size: 20, color: c.muted)),
                ),
                title: '举报',
                subtitle: '广告、骚扰或其他不合适的内容',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(
                    '/report',
                    arguments: ReportArgs(
                      targetType: 'USER',
                      targetId: p.id,
                      targetName: p.nickname,
                      targetSub: p.metaSummary,
                    ),
                  );
                },
              ),
              UniListRow(
                leading: SizedBox(
                  width: 24,
                  height: 28,
                  child: Center(child: AppIcon('shield-check-outline', size: 20, color: c.coralInk)),
                ),
                title: '拉黑',
                subtitle: '彼此不再出现在广场和推荐里',
                onTap: () {
                  Navigator.of(context).pop();
                  _confirmBlock(p);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          UniButton('先不操作', kind: UniButtonKind.secondary, block: true, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  Future<void> _toggleLike(PostCardModel post) async {
    if (_likeBusy.contains(post.id)) return;
    _likeBusy.add(post.id);
    try {
      final repo = ref.read(postRepositoryProvider);
      final res = post.liked ? await repo.unlikePost(post.id) : await repo.likePost(post.id);
      if (!mounted) return;
      setState(() {
        _posts = _posts
            .map((p) => p.id == post.id ? p.copyWith(liked: res.liked, likeCount: res.likeCount) : p)
            .toList();
      });
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _likeBusy.remove(post.id);
    }
  }

  Future<void> _toggleFavorite(PostCardModel post) async {
    if (_favBusy.contains(post.id)) return;
    _favBusy.add(post.id);
    try {
      final repo = ref.read(postRepositoryProvider);
      final res = post.favorited ? await repo.unfavoritePost(post.id) : await repo.favoritePost(post.id);
      if (!mounted) return;
      setState(() {
        _posts = _posts
            .map((p) => p.id == post.id
                ? p.copyWith(favorited: res.favorited, favoriteCount: res.favoriteCount)
                : p)
            .toList();
      });
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _favBusy.remove(post.id);
    }
  }

  Future<void> _pickAndUploadCover(double aspectRatio) async {
    if (_uploadingCover) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final validationError = validatePickedImageBytes(bytes);
      if (validationError != null) {
        if (mounted) showUniToast(context, validationError);
        return;
      }
      if (!mounted) return;
      final cropped = await showImageCropperModal(
        context,
        imageBytes: bytes,
        filename: picked.name.isNotEmpty ? picked.name : 'cover.png',
        aspectRatio: aspectRatio,
        cropShape: CropShape.rect,
        title: '裁剪背景图',
        maxOutputDimension: 1080,
      );
      if (cropped == null || !mounted) return;
      if (cropped.bytes.length > kMaxUploadImageBytes) {
        showUniToast(context, '图片不能超过 10MB，请换一张再试。');
        return;
      }

      setState(() {
        _localCoverPreviewBytes = cropped.bytes;
        _uploadingCover = true;
      });
      final updated = await ref.read(userRepositoryProvider).uploadCover(
            bytes: cropped.bytes,
            filename: cropped.filename,
          );
      ref.read(sessionProvider.notifier).setUser(updated);
      if (!mounted) return;
      setState(() {
        _profile = _profile?.copyWith(coverUrl: updated.profile.coverUrl);
        _uploadingCover = false;
      });
      showUniToast(context, '背景图已更新。');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _localCoverPreviewBytes = null;
        _uploadingCover = false;
      });
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localCoverPreviewBytes = null;
        _uploadingCover = false;
      });
      showUniToast(context, '上传背景图失败，请重试。');
    }
  }

  Widget _buildActions(UserCardModel p, {required bool isSelf}) {
    if (isSelf) {
      return UniButton(
        '编辑资料',
        icon: 'pencil-outline',
        block: true,
        kind: UniButtonKind.soft,
        onTap: () async {
          await Navigator.of(context).pushNamed('/edit-profile');
          if (mounted) _load(reset: true);
        },
      );
    }

    if (_relation == 'FRIEND' || _relation == 'PENDING_SENT' || _relation == 'PENDING_OUT') {
      final isFriend = _relation == 'FRIEND';
      return Row(
        children: [
          FriendStatusIconButton(
            status: isFriend ? FriendActionStatus.friend : FriendActionStatus.pending,
            size: 48,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: UniButton(
              isFriend ? '私聊' : '先私聊',
              icon: 'message-outline',
              kind: isFriend ? UniButtonKind.soft : UniButtonKind.ghost,
              block: true,
              onTap: () => _openChat(p),
            ),
          ),
        ],
      );
    }

    final Widget primaryBtn = switch (_relation) {
      'PENDING_RECEIVED' || 'PENDING_IN' => UniButton(
          '去处理申请',
          icon: 'user-check-outline',
          block: true,
          kind: UniButtonKind.sun,
          onTap: () async {
            await Navigator.of(context).pushNamed('/friend-requests');
            if (mounted) _load(reset: true);
          },
        ),
      _ => UniButton(
          '加个好友',
          icon: 'user-plus-outline',
          block: true,
          kind: UniButtonKind.primary,
          onTap: () => _openFriend(p),
        ),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final total = constraints.maxWidth;
        final friendW = (total - 10) * 0.58;
        return Row(
          children: [
            SizedBox(width: friendW, child: primaryBtn),
            const SizedBox(width: 10),
            SizedBox(
              width: total - friendW - 10,
              child: UniButton(
                _relation == 'FRIEND' ? '私聊' : '先私聊',
                icon: 'message-outline',
                kind: UniButtonKind.ghost,
                block: true,
                onTap: () => _openChat(p),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = _profile;
    final currentUserId = ref.watch(sessionProvider).user?.id;
    final isSelf = _isSelfFor(currentUserId);
    return UniScaffold(
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: () => _load(reset: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(
                title: isSelf ? '我的主页' : '认识一下',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null || p == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error ?? '用户不存在或不可见。', style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 12),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: () => _load(reset: true)),
                      ],
                    ),
                  ),
                )
              else ...[
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: c.line),
                    boxShadow: c.shadowMd,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _cover(context, p, isSelf: isSelf),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 56, 18, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.nickname,
                                            style: uiSerif(
                                              size: 28,
                                              weight: FontWeight.w800,
                                              color: c.ink,
                                              height: 1.3,
                                              letterSpacing: -0.56,
                                            ),
                                          ),
                                          if (p.metaSummary.isNotEmpty || p.roleSummary.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              [p.metaSummary, p.roleSummary].where((e) => e.isNotEmpty).join(' · '),
                                              style: uiSans(size: 12, color: c.muted, height: 1.55),
                                            ),
                                          ],
                                          const SizedBox(height: 6),
                                          Text(
                                            p.online ? '当前在线' : '离线',
                                            style: uiSans(
                                              size: 12,
                                              weight: FontWeight.w600,
                                              color: p.online ? c.sageInk : c.muted,
                                              height: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isSelf)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(50),
                                        onTap: () => _openMore(p),
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
                                          child: AppIcon('dots-outline', size: 22, color: c.ink),
                                        ),
                                      ),
                                  ],
                                ),
                                if (p.currentStatus != null && p.currentStatus!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                                    decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
                                    child: Text(
                                      '“${p.currentStatus!.trim()}”',
                                      style: uiSans(size: 15.5, weight: FontWeight.w500, color: c.ink, height: 1.6),
                                    ),
                                  ),
                                ],
                                if (p.bio != null && p.bio!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    p.bio!.trim(),
                                    style: uiSans(size: 14, color: c.ink2, height: 1.75),
                                  ),
                                ],
                                if (p.tags.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (var k = 0; k < p.tags.length; k++)
                                        GestureDetector(
                                          onTap: () => Navigator.of(context).pushNamed(
                                            '/tag-users',
                                            arguments: TagUsersArgs(tagId: p.tags[k].id, tagName: p.tags[k].name),
                                          ),
                                          child: UniTag(
                                            '#${p.tags[k].name}',
                                            kind: k == 0
                                                ? UniTagKind.solidPrimary
                                                : k == 2
                                                    ? UniTagKind.sun
                                                    : UniTagKind.neutral,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 18),
                                _buildActions(p, isSelf: isSelf),
                                if (p.city != null && p.city!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Text(p.city!.trim(), style: uiSans(size: 12, color: c.muted, height: 1.5)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        top: 98,
                        left: 18,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: c.surface,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: c.surface, spreadRadius: 4)],
                          ),
                          child: Avatar(
                            avatarInitial(p.nickname),
                            tone: avatarToneForId(p.id),
                            size: 76,
                            imageUrl: p.avatarUrl,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SectionTitle(
                  isSelf ? '我的动态' : 'TA 的动态',
                  trailing: Text('$_totalPosts 条', style: uiSans(size: 13, color: c.muted, height: 1.6)),
                ),
                if (_posts.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.lineStrong),
                    ),
                    child: Text(
                      '暂时还没有可见的动态。',
                      textAlign: TextAlign.center,
                      style: uiSans(size: 13, color: c.muted),
                    ),
                  )
                else ...[
                  for (final post in _posts)
                    PostFeedCard(
                      post: post,
                      showAuthor: false,
                      topMargin: 12,
                      onTap: () async {
                        await Navigator.of(context).pushNamed(
                          '/post-detail',
                          arguments: PostDetailArgs(post.id),
                        );
                        if (mounted) _load(reset: true);
                      },
                      onLikeTap: () => _toggleLike(post),
                      onFavoriteTap: () => _toggleFavorite(post),
                      onImageTap: (idx) => Navigator.of(context).pushNamed(
                        '/image-viewer',
                        arguments: ImageViewerArgs(imageUrls: post.images, initialIndex: idx),
                      ),
                    ),
                  if (_posts.length < _totalPosts) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: UniButton(
                        _loadingMore ? '加载中…' : '加载更多（${_posts.length} / $_totalPosts）',
                        kind: UniButtonKind.secondary,
                        small: true,
                        disabled: _loadingMore,
                        onTap: () => _load(reset: false),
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

  Widget _cover(BuildContext context, UserCardModel p, {required bool isSelf}) {
    final c = context.c;
    final resolvedCoverUrl = AppConfig.resolveMediaUrl(p.coverUrl);
    return LayoutBuilder(
      builder: (context, constraints) {
        final coverWidth = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 350.0;
        final aspectRatio = (coverWidth / 136.0).clamp(1.2, 4.0);
        return SizedBox(
          height: 136,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF547DF0)],
                        stops: [0, 0.56, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -20,
                  bottom: -76,
                  child: Transform.rotate(
                    angle: -10 * math.pi / 180,
                    child: Container(
                      width: 332,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 20),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 18,
                  right: 26,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: c.sun,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.16), spreadRadius: 16)],
                    ),
                  ),
                ),
                if (_localCoverPreviewBytes != null)
                  Positioned.fill(
                    child: Image.memory(
                      _localCoverPreviewBytes!,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (resolvedCoverUrl.isNotEmpty)
                  Positioned.fill(
                    child: Image.network(
                      resolvedCoverUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                if (isSelf)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _uploadingCover ? null : () => _pickAndUploadCover(aspectRatio),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_uploadingCover)
                                    const SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white),
                                    )
                                  else
                                    const AppIcon('camera-outline', size: 14, color: Colors.white),
                                  const SizedBox(width: 5),
                                  Text(
                                    _uploadingCover ? '上传中…' : '更换背景',
                                    style: uiSans(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
