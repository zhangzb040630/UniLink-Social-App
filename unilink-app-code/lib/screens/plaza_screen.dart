import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/network/page_result.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/friend/models/friend_models.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/post/models/post_models.dart';
import '../features/post/providers/post_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class _PlazaFilter {
  final List<int> tagIds;
  final Map<int, String> tagNames;
  final String? gender; // MALE | FEMALE | null
  final int? ageMin;
  final int? ageMax;
  final String? ageLabel;
  final String city;
  final String keyword;

  const _PlazaFilter({
    this.tagIds = const [],
    this.tagNames = const {},
    this.gender,
    this.ageMin,
    this.ageMax,
    this.ageLabel,
    this.city = '',
    this.keyword = '',
  });

  int get activeCount {
    var n = tagIds.length;
    if (gender != null && gender!.isNotEmpty) n++;
    if (ageMin != null || ageMax != null) n++;
    if (city.trim().isNotEmpty) n++;
    if (keyword.trim().isNotEmpty) n++;
    return n;
  }

  _PlazaFilter copyWith({
    List<int>? tagIds,
    Map<int, String>? tagNames,
    String? gender,
    bool clearGender = false,
    int? ageMin,
    int? ageMax,
    String? ageLabel,
    bool clearAge = false,
    String? city,
    String? keyword,
  }) {
    return _PlazaFilter(
      tagIds: tagIds ?? this.tagIds,
      tagNames: tagNames ?? this.tagNames,
      gender: clearGender ? null : (gender ?? this.gender),
      ageMin: clearAge ? null : (ageMin ?? this.ageMin),
      ageMax: clearAge ? null : (ageMax ?? this.ageMax),
      ageLabel: clearAge ? null : (ageLabel ?? this.ageLabel),
      city: city ?? this.city,
      keyword: keyword ?? this.keyword,
    );
  }
}

class PlazaScreen extends ConsumerStatefulWidget {
  const PlazaScreen({super.key});
  @override
  ConsumerState<PlazaScreen> createState() => _PlazaScreenState();
}

class _PlazaScreenState extends ConsumerState<PlazaScreen> {
  static const _pageSize = 20;

  int _tab = 0;
  _PlazaFilter _filter = const _PlazaFilter();

  List<UserCardModel> _people = const [];
  int _peoplePage = 1;
  int _peopleTotal = 0;
  bool _peopleLoading = true;
  bool _peopleLoadingMore = false;
  String? _peopleError;
  final Set<int> _friendIds = {};
  final Set<int> _sentFriendIds = {};

  List<PostCardModel> _posts = const [];
  int _postsPage = 1;
  int _postsTotal = 0;
  bool _postsLoaded = false;
  bool _postsLoading = false;
  bool _postsLoadingMore = false;
  String? _postsError;
  final Set<int> _likeBusy = {};
  final Set<int> _favBusy = {};

  @override
  void initState() {
    super.initState();
    _loadPeople(reset: true);
    _loadFriendStates();
  }

  Future<void> _loadFriendStates() async {
    try {
      final results = await Future.wait([
        ref.read(friendRepositoryProvider).listFriends(),
        ref.read(friendRepositoryProvider).listRequests(type: 'sent', page: 1, pageSize: 50),
      ]);
      if (!mounted) return;
      final friends = results[0] as List<UserCardModel>;
      final sentPage = results[1] as PageResult<FriendRequestModel>;
      setState(() {
        _friendIds
          ..clear()
          ..addAll(friends.map((u) => u.id));
        _sentFriendIds
          ..clear()
          ..addAll(
            sentPage.list
                .where((r) => r.isPending)
                .map((r) => r.toUserId != 0 ? r.toUserId : r.user.id),
          );
      });
    } catch (_) {
      // 好友关系加载失败不影响广场卡片主列表显示。
    }
  }

  Future<void> _loadPeople({required bool reset}) async {
    if (reset) {
      setState(() {
        _peopleLoading = true;
        _peopleError = null;
        _peoplePage = 1;
      });
    } else {
      if (_peopleLoadingMore) return;
      setState(() => _peopleLoadingMore = true);
    }

    final targetPage = reset ? 1 : _peoplePage + 1;
    try {
      final page = await ref.read(userRepositoryProvider).searchPlaza(
            tagIds: _filter.tagIds.isEmpty ? null : _filter.tagIds,
            gender: _filter.gender,
            ageMin: _filter.ageMin,
            ageMax: _filter.ageMax,
            city: _filter.city.trim().isEmpty ? null : _filter.city.trim(),
            keyword: _filter.keyword.trim().isEmpty ? null : _filter.keyword.trim(),
            page: targetPage,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _people = reset ? page.list : [..._people, ...page.list];
        _peoplePage = targetPage;
        _peopleTotal = page.total;
        _peopleLoading = false;
        _peopleLoadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _peopleError = e.message;
          _peopleLoading = false;
          _peopleLoadingMore = false;
        });
      } else {
        setState(() => _peopleLoadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _peopleError = '加载广场资料失败，请重试。';
          _peopleLoading = false;
          _peopleLoadingMore = false;
        });
      } else {
        setState(() => _peopleLoadingMore = false);
        showUniToast(context, '加载更多失败，请重试。');
      }
    }
  }

  Future<void> _loadPosts({required bool reset}) async {
    if (reset) {
      setState(() {
        _postsLoading = true;
        _postsError = null;
        _postsPage = 1;
      });
    } else {
      if (_postsLoadingMore) return;
      setState(() => _postsLoadingMore = true);
    }

    final targetPage = reset ? 1 : _postsPage + 1;
    try {
      final page = await ref.read(postRepositoryProvider).listFeed(
            page: targetPage,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _posts = reset ? page.list : [..._posts, ...page.list];
        _postsPage = targetPage;
        _postsTotal = page.total;
        _postsLoaded = true;
        _postsLoading = false;
        _postsLoadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _postsError = e.message;
          _postsLoading = false;
          _postsLoadingMore = false;
        });
      } else {
        setState(() => _postsLoadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _postsError = '加载动态失败，请重试。';
          _postsLoading = false;
          _postsLoadingMore = false;
        });
      } else {
        setState(() => _postsLoadingMore = false);
        showUniToast(context, '加载更多失败，请重试。');
      }
    }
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

  Future<void> _openFilter() async {
    List<TagModel> allTags = const [];
    try {
      allTags = await ref.read(authRepositoryProvider).listTags();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      // 允许无标签列表继续按城市/性别/年龄筛选。
    }
    if (!mounted) return;
    showUniSheet(
      context,
      _FilterSheet(
        initial: _filter,
        tags: allTags,
        onApply: (next) {
          setState(() => _filter = next);
          _loadPeople(reset: true);
        },
      ),
    );
  }

  void _openAdd() {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '想添点什么？',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(
                child: _AddOption(
                  title: '发帖子',
                  icon: 'pencil-outline',
                  iconBg: c.primarySoft,
                  iconFg: c.primarySoftInk,
                  onTap: () async {
                    Navigator.of(context).pop();
                    final created = await Navigator.of(context).pushNamed('/publish');
                    if (created == true && mounted) {
                      setState(() => _tab = 1);
                      _loadPosts(reset: true);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AddOption(
                  title: '创建队伍',
                  icon: 'users-outline',
                  iconBg: c.sunSoft,
                  iconFg: c.sunSoftInk,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamed('/create-team');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openFriend(UserCardModel user) {
    showFriendRequestSheet(
      context,
      user.nickname,
      hint: '比如：我也在学摄影，周日想一起去运河边走走。',
      onSubmit: (msg) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(user.id, message: msg);
          if (mounted) {
            setState(() => _sentFriendIds.add(user.id));
            showUniToast(context, '好友申请已发给${user.nickname}。');
          }
          return true;
        } on ApiException catch (e) {
          if (mounted) {
            if (e.code == 20001) {
              setState(() => _friendIds.add(user.id));
            } else if (e.code == 20002) {
              setState(() => _sentFriendIds.add(user.id));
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

  String _commonTagHint(UserCardModel person, Set<int> myTagIds, String? myCity) {
    final common = person.tags.where((t) => myTagIds.contains(t.id)).length;
    final sameCity = myCity != null &&
        myCity.trim().isNotEmpty &&
        person.city != null &&
        person.city!.trim() == myCity.trim();
    if (common > 0 && sameCity) return '同城 · 你们有 $common 个同频标签';
    if (common > 0) return '你们有 $common 个同频标签';
    if (sameCity) return '都在 ${person.city!.trim()}';
    return '去认识一下新朋友';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'plaza',
      child: Stack(
        children: [
          RefreshIndicator(
            color: c.primary,
            backgroundColor: c.surface,
            onRefresh: () async {
              if (_tab == 0) {
                await Future.wait([
                  _loadPeople(reset: true),
                  _loadFriendStates(),
                ]);
              } else {
                await _loadPosts(reset: true);
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 86),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageHeader(
                    kicker: '日光会客厅 · 广场',
                    title: '今天，想认识谁？',
                    trailing: IconCircleButton(
                      'search-outline',
                      onTap: () => Navigator.of(context).pushNamed('/search'),
                    ),
                  ),
                  const _PlazaHello(),
                  const SizedBox(height: 2),
                  SegmentedTabs(
                    labels: const ['逛资料卡', '看动态'],
                    selected: _tab,
                    onChanged: (v) {
                      setState(() => _tab = v);
                      if (v == 1 && !_postsLoaded && !_postsLoading) {
                        _loadPosts(reset: true);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  if (_tab == 0) _peopleTab(c) else _feedTab(c),
                ],
              ),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 14,
            child: Material(
              color: c.primary,
              shape: const CircleBorder(),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _openAdd,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      const BoxShadow(color: Color(0x38201F48), blurRadius: 22, offset: Offset(0, 8)),
                      ...c.buttonEdge,
                    ],
                  ),
                  child: Center(child: AppIcon('plus-outline', size: 26, color: c.primaryInk)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _peopleTab(UniColors c) {
    final me = ref.watch(sessionProvider).user;
    final myTagIds = me?.profile.tags.map((t) => t.id).toSet() ?? const <int>{};
    final myCity = me?.profile.city;
    final filterCount = _filter.activeCount;
    final cityChipActive = myCity != null && myCity.trim().isNotEmpty && _filter.city.trim() == myCity.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill(
                filterCount > 0 ? '筛选 ($filterCount)' : '筛选',
                icon: 'filter-outline',
                active: true,
                onTap: _openFilter,
              ),
              if (myCity != null && myCity.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                FilterPill(
                  myCity.trim(),
                  active: cityChipActive,
                  selectable: true,
                  onTap: () {
                    setState(() {
                      _filter = _filter.copyWith(city: cityChipActive ? '' : myCity.trim());
                    });
                    _loadPeople(reset: true);
                  },
                ),
              ],
              if (_filter.gender != null) ...[
                const SizedBox(width: 8),
                FilterPill(
                  '${genderLabel(_filter.gender)} ×',
                  selectable: true,
                  active: true,
                  onTap: () {
                    setState(() => _filter = _filter.copyWith(clearGender: true));
                    _loadPeople(reset: true);
                  },
                ),
              ],
              if (_filter.ageLabel != null) ...[
                const SizedBox(width: 8),
                FilterPill(
                  '${_filter.ageLabel} ×',
                  selectable: true,
                  active: true,
                  onTap: () {
                    setState(() => _filter = _filter.copyWith(clearAge: true));
                    _loadPeople(reset: true);
                  },
                ),
              ],
              for (final id in _filter.tagIds) ...[
                const SizedBox(width: 8),
                FilterPill(
                  '#${_filter.tagNames[id] ?? id} ×',
                  selectable: true,
                  active: true,
                  onTap: () {
                    final nextIds = _filter.tagIds.where((e) => e != id).toList();
                    setState(() => _filter = _filter.copyWith(tagIds: nextIds));
                    _loadPeople(reset: true);
                  },
                ),
              ],
              if (filterCount > 0) ...[
                const SizedBox(width: 8),
                FilterPill(
                  '清空',
                  onTap: () {
                    setState(() => _filter = const _PlazaFilter());
                    _loadPeople(reset: true);
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_peopleLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          )
        else if (_peopleError != null)
          _errorBox(c, _peopleError!, () => _loadPeople(reset: true))
        else if (_people.isEmpty)
          _emptyBox(
            c,
            icon: 'users-outline',
            title: '暂时没有找到符合条件的人',
            sub: filterCount > 0 ? '换个筛选条件或清空试试看。' : '晚点再回广场看看吧。',
            actionLabel: filterCount > 0 ? '清空筛选' : null,
            onAction: filterCount > 0
                ? () {
                    setState(() => _filter = const _PlazaFilter());
                    _loadPeople(reset: true);
                  }
                : null,
          )
        else ...[
          for (var i = 0; i < _people.length; i++) ...[
            if (i == 0) const SizedBox(height: 10) else const SizedBox(height: 27),
            _personCard(context, _people[i], i, _commonTagHint(_people[i], myTagIds, myCity)),
          ],
          const SizedBox(height: 18),
          if (_people.length < _peopleTotal)
            Center(
              child: UniButton(
                _peopleLoadingMore ? '加载中…' : '加载更多（${_people.length} / $_peopleTotal）',
                kind: UniButtonKind.secondary,
                small: true,
                disabled: _peopleLoadingMore,
                onTap: () => _loadPeople(reset: false),
              ),
            )
          else
            Center(
              child: Text('广场慢慢逛，已经到底啦。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
            ),
        ],
      ],
    );
  }

  Future<void> _openProfile(int userId) async {
    await Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(userId));
    if (mounted) {
      _loadFriendStates();
    }
  }

  Widget _personCard(BuildContext context, UserCardModel p, int i, String sameHint) {
    final c = context.c;
    final isFriend = _friendIds.contains(p.id);
    final sent = _sentFriendIds.contains(p.id);
    final facts = [p.metaSummary, p.roleSummary].where((e) => e.isNotEmpty).join(' · ');
    final statusText = (p.currentStatus?.trim().isNotEmpty == true)
        ? p.currentStatus!.trim()
        : (p.bio?.trim().isNotEmpty == true ? p.bio!.trim() : '还没有写此刻的状态。');

    return StickyCard(
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 15),
      variant: i,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _openProfile(p.id),
                child: Avatar(
                  avatarInitial(p.nickname),
                  tone: avatarToneForId(p.id),
                  size: 64,
                  imageUrl: p.avatarUrl,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openProfile(p.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.nickname,
                        style: uiSerif(
                          size: 22,
                          weight: FontWeight.w800,
                          color: c.ink,
                          height: 1.3,
                          letterSpacing: -0.44,
                        ),
                      ),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(facts, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                      ],
                    ],
                  ),
                ),
              ),
              if (isFriend || sent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        isFriend ? 'check-outline' : 'clock-outline',
                        size: 14,
                        color: c.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isFriend ? '已添加' : '已申请',
                        style: uiSans(size: 12, weight: FontWeight.w600, color: c.muted, height: 1.3),
                      ),
                    ],
                  ),
                )
              else
                Transform.translate(
                  offset: const Offset(4, -3),
                  child: IconCircleButton(
                    'user-plus-outline',
                    size: 44,
                    color: c.primarySoftInk,
                    background: c.primarySoft,
                    borderColor: Colors.transparent,
                    onTap: () => _openFriend(p),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(statusText, style: uiSans(size: 16, color: c.ink, height: 1.65, letterSpacing: -0.08)),
          if (p.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var k = 0; k < p.tags.length && k < 6; k++)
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
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(sameHint, style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openProfile(p.id),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '去看看 TA',
                        style: uiSans(
                          size: 13,
                          weight: FontWeight.w700,
                          color: c.primarySoftInk,
                          height: 1.4,
                        ),
                      ),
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

  Widget _feedTab(UniColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_postsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          )
        else if (_postsError != null)
          _errorBox(c, _postsError!, () => _loadPosts(reset: true))
        else if (_posts.isEmpty)
          _emptyBox(
            c,
            icon: 'pencil-outline',
            title: '还没有可见的动态',
            sub: '发一条你自己的日常，大家就能在这里看到。',
            actionLabel: '发一条动态',
            onAction: () async {
              final created = await Navigator.of(context).pushNamed('/publish');
              if (created == true && mounted) _loadPosts(reset: true);
            },
          )
        else ...[
          for (final post in _posts)
            PostFeedCard(
              post: post,
              onAuthorTap: () => Navigator.of(context).pushNamed(
                '/profile',
                arguments: ProfileArgs(post.author.id),
              ),
              onTap: () async {
                await Navigator.of(context).pushNamed(
                  '/post-detail',
                  arguments: PostDetailArgs(post.id),
                );
                if (mounted) _loadPosts(reset: true);
              },
              onLikeTap: () => _toggleLike(post),
              onFavoriteTap: () => _toggleFavorite(post),
              onImageTap: (idx) => Navigator.of(context).pushNamed(
                '/image-viewer',
                arguments: ImageViewerArgs(imageUrls: post.images, initialIndex: idx),
              ),
            ),
          const SizedBox(height: 18),
          if (_posts.length < _postsTotal)
            Center(
              child: UniButton(
                _postsLoadingMore ? '加载中…' : '加载更多（${_posts.length} / $_postsTotal）',
                kind: UniButtonKind.secondary,
                small: true,
                disabled: _postsLoadingMore,
                onTap: () => _loadPosts(reset: false),
              ),
            )
          else
            Center(
              child: Text('先看到这里，去发一条你自己的吧。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
            ),
        ],
      ],
    );
  }

  Widget _errorBox(UniColors c, String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Center(
        child: Column(
          children: [
            Text(message, style: uiSans(size: 13, color: c.danger)),
            const SizedBox(height: 10),
            UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: onRetry),
          ],
        ),
      ),
    );
  }

  Widget _emptyBox(
    UniColors c, {
    required String icon,
    required String title,
    required String sub,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.lineStrong),
      ),
      child: Column(
        children: [
          AppIcon(icon, size: 32, color: c.muted),
          const SizedBox(height: 8),
          Text(title, style: uiSans(size: 15, weight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 4),
          Text(sub, textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            UniButton(actionLabel, kind: UniButtonKind.soft, small: true, onTap: onAction),
          ],
        ],
      ),
    );
  }
}

class _PlazaHello extends StatelessWidget {
  const _PlazaHello();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: c.shadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -46,
            right: -30,
            child: Container(
              width: 154,
              height: 154,
              decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            top: -10,
            right: 14,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: c.sunLine, width: 1.5),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(
                      'TODAY AT THE PLAZA',
                      style: uiSans(
                        size: 12,
                        weight: FontWeight.w700,
                        color: c.primaryInk.withValues(alpha: 0.9),
                        height: 1.5,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 232),
                  child: Text(
                    '把想做的事说出来，\n同频的人会举手。',
                    style: uiSerif(
                      size: 20,
                      weight: FontWeight.w800,
                      color: c.primaryInk,
                      height: 1.48,
                      letterSpacing: -0.3,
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
}

class _AddOption extends StatelessWidget {
  final String title, icon;
  final Color iconBg, iconFg;
  final VoidCallback onTap;
  const _AddOption({required this.title, required this.icon, required this.iconBg, required this.iconFg, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 112,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
                    child: AppIcon(icon, size: 23, color: iconFg),
                  ),
                  const SizedBox(height: 14),
                  Text(title, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.4)),
                ],
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: AppIcon('arrow-right-outline', size: 17, color: c.primarySoftInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final _PlazaFilter initial;
  final List<TagModel> tags;
  final ValueChanged<_PlazaFilter> onApply;
  const _FilterSheet({
    required this.initial,
    required this.tags,
    required this.onApply,
  });
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const _ageRanges = [
    ('18–25', 18, 25),
    ('26–35', 26, 35),
    ('36–50', 36, 50),
    ('51+', 51, null),
  ];

  late final Set<int> _selectedTagIds;
  late final TextEditingController _city;
  late final TextEditingController _keyword;
  String? _gender;
  String? _ageLabel;
  int? _ageMin;
  int? _ageMax;

  @override
  void initState() {
    super.initState();
    _selectedTagIds = Set.of(widget.initial.tagIds);
    _city = TextEditingController(text: widget.initial.city);
    _keyword = TextEditingController(text: widget.initial.keyword);
    _gender = widget.initial.gender;
    _ageLabel = widget.initial.ageLabel;
    _ageMin = widget.initial.ageMin;
    _ageMax = widget.initial.ageMax;
  }

  @override
  void dispose() {
    _city.dispose();
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tagNames = {for (final t in widget.tags) t.id: t.name};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UniSheetHeader(
          title: '想遇见什么样的人？',
          onClose: () => Navigator.of(context).pop(),
        ),
        if (widget.tags.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(child: FieldLabel('兴趣 / 需求')),
              Text(_selectedTagIds.isEmpty ? '不限' : '${_selectedTagIds.length} 项', style: uiSans(size: 12, color: c.muted, height: 1.5)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in widget.tags.take(24))
                FilterPill(
                  tag.name,
                  selectable: true,
                  active: _selectedTagIds.contains(tag.id),
                  onTap: () => setState(() {
                    if (_selectedTagIds.contains(tag.id)) {
                      _selectedTagIds.remove(tag.id);
                    } else {
                      _selectedTagIds.add(tag.id);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 17),
        ],
        Row(
          children: [
            const Expanded(child: FieldLabel('性别')),
            Text('单选', style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterPill('不限', selectable: true, active: _gender == null, onTap: () => setState(() => _gender = null)),
            FilterPill('男', selectable: true, active: _gender == 'MALE', onTap: () => setState(() => _gender = 'MALE')),
            FilterPill('女', selectable: true, active: _gender == 'FEMALE', onTap: () => setState(() => _gender = 'FEMALE')),
          ],
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            const Expanded(child: FieldLabel('年龄段')),
            Text('单选', style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterPill(
              '不限',
              selectable: true,
              active: _ageLabel == null,
              onTap: () => setState(() {
                _ageLabel = null;
                _ageMin = null;
                _ageMax = null;
              }),
            ),
            for (final r in _ageRanges)
              FilterPill(
                r.$1,
                selectable: true,
                active: _ageLabel == r.$1,
                onTap: () => setState(() {
                  _ageLabel = r.$1;
                  _ageMin = r.$2;
                  _ageMax = r.$3;
                }),
              ),
          ],
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            const Expanded(child: FieldLabel('城市 / 关键词')),
            Text('选填', style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        const FieldLabel('城市'),
        const SizedBox(height: 6),
        UniTextField(controller: _city, hint: '比如：杭州'),
        const SizedBox(height: 12),
        const FieldLabel('学校、职业或昵称关键词'),
        const SizedBox(height: 6),
        UniTextField(controller: _keyword, hint: '比如：中国美院、摄影'),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: UniButton(
                '重置',
                kind: UniButtonKind.secondary,
                onTap: () => setState(() {
                  _selectedTagIds.clear();
                  _gender = null;
                  _ageLabel = null;
                  _ageMin = null;
                  _ageMax = null;
                  _city.clear();
                  _keyword.clear();
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniButton(
                '看看这些人',
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onApply(_PlazaFilter(
                    tagIds: _selectedTagIds.toList(),
                    tagNames: tagNames,
                    gender: _gender,
                    ageMin: _ageMin,
                    ageMax: _ageMax,
                    ageLabel: _ageLabel,
                    city: _city.text.trim(),
                    keyword: _keyword.text.trim(),
                  ));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
