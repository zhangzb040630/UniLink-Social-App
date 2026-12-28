import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const _pageSize = 20;

  final _q = TextEditingController();
  Timer? _debounce;
  int _tab = 0;
  String _activeKeyword = '';
  int _searchToken = 0;

  List<SearchUserItemModel> _users = const [];
  int _userPage = 1;
  int _userTotal = 0;
  bool _userLoading = false;
  bool _userLoadingMore = false;
  String? _userError;
  String _userKeywordLoaded = '';

  List<TeamCardModel> _teams = const [];
  int _teamPage = 1;
  int _teamTotal = 0;
  bool _teamLoading = false;
  bool _teamLoadingMore = false;
  String? _teamError;
  String _teamKeywordLoaded = '';

  List<SearchTagItemModel> _tags = const [];
  bool _tagLoading = false;
  String? _tagError;
  String _tagKeywordLoaded = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    setState(() {});
    _debounce?.cancel();
    final kw = raw.trim();
    if (kw.isEmpty) {
      _searchToken++;
      setState(() {
        _activeKeyword = '';
        _users = const [];
        _teams = const [];
        _tags = const [];
        _userError = null;
        _teamError = null;
        _tagError = null;
        _userKeywordLoaded = '';
        _teamKeywordLoaded = '';
        _tagKeywordLoaded = '';
        _userLoading = false;
        _teamLoading = false;
        _tagLoading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _triggerSearch(kw));
  }

  void _applyWord(String word) {
    _debounce?.cancel();
    _q.text = word;
    _q.selection = TextSelection.fromPosition(TextPosition(offset: word.length));
    _triggerSearch(word);
  }

  void _triggerSearch(String kw) {
    final trimmed = kw.trim();
    if (trimmed.isEmpty) return;
    setState(() => _activeKeyword = trimmed);
    _fetchCurrentTab(reset: true);
  }

  void _fetchCurrentTab({required bool reset}) {
    if (_activeKeyword.isEmpty) return;
    if (_tab == 0) {
      _searchUsers(reset: reset);
    } else if (_tab == 1) {
      _searchTeams(reset: reset);
    } else {
      _searchTags();
    }
  }

  Future<void> _searchUsers({required bool reset}) async {
    final kw = _activeKeyword;
    if (kw.isEmpty) return;
    if (reset) {
      setState(() {
        _userLoading = true;
        _userError = null;
        _userPage = 1;
      });
    } else {
      if (_userLoadingMore) return;
      setState(() => _userLoadingMore = true);
    }
    final token = ++_searchToken;
    final targetPage = reset ? 1 : _userPage + 1;
    try {
      final page = await ref.read(userRepositoryProvider).searchUsers(kw, page: targetPage, pageSize: _pageSize);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _users = reset ? page.list : [..._users, ...page.list];
        _userPage = targetPage;
        _userTotal = page.total;
        _userKeywordLoaded = kw;
        _userLoading = false;
        _userLoadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted || token != _searchToken) return;
      if (reset) {
        setState(() {
          _userError = e.message;
          _userLoading = false;
          _userLoadingMore = false;
        });
      } else {
        setState(() => _userLoadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted || token != _searchToken) return;
      if (reset) {
        setState(() {
          _userError = '搜索用户失败，请重试。';
          _userLoading = false;
          _userLoadingMore = false;
        });
      } else {
        setState(() => _userLoadingMore = false);
        showUniToast(context, '加载更多失败。');
      }
    }
  }

  Future<void> _searchTeams({required bool reset}) async {
    final kw = _activeKeyword;
    if (kw.isEmpty) return;
    if (reset) {
      setState(() {
        _teamLoading = true;
        _teamError = null;
        _teamPage = 1;
      });
    } else {
      if (_teamLoadingMore) return;
      setState(() => _teamLoadingMore = true);
    }
    final token = ++_searchToken;
    final targetPage = reset ? 1 : _teamPage + 1;
    try {
      final page = await ref.read(teamRepositoryProvider).searchTeams(kw, page: targetPage, pageSize: _pageSize);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _teams = reset ? page.list : [..._teams, ...page.list];
        _teamPage = targetPage;
        _teamTotal = page.total;
        _teamKeywordLoaded = kw;
        _teamLoading = false;
        _teamLoadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted || token != _searchToken) return;
      if (reset) {
        setState(() {
          _teamError = e.message;
          _teamLoading = false;
          _teamLoadingMore = false;
        });
      } else {
        setState(() => _teamLoadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted || token != _searchToken) return;
      if (reset) {
        setState(() {
          _teamError = '搜索队伍失败，请重试。';
          _teamLoading = false;
          _teamLoadingMore = false;
        });
      } else {
        setState(() => _teamLoadingMore = false);
        showUniToast(context, '加载更多失败。');
      }
    }
  }

  Future<void> _searchTags() async {
    final kw = _activeKeyword;
    if (kw.isEmpty) return;
    setState(() {
      _tagLoading = true;
      _tagError = null;
    });
    final token = ++_searchToken;
    try {
      final list = await ref.read(userRepositoryProvider).searchTags(kw);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _tags = list;
        _tagKeywordLoaded = kw;
        _tagLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || token != _searchToken) return;
      setState(() {
        _tagError = e.message;
        _tagLoading = false;
      });
    } catch (_) {
      if (!mounted || token != _searchToken) return;
      setState(() {
        _tagError = '搜索标签失败，请重试。';
        _tagLoading = false;
      });
    }
  }

  void _sendFriend(SearchUserItemModel item) {
    final user = item.user;
    showFriendRequestSheet(
      context,
      user.nickname,
      hint: '比如：看到你也喜欢这个话题，交个朋友吧？',
      onSubmit: (msg) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(user.id, message: msg);
          if (mounted) {
            setState(() {
              _users = _users
                  .map((e) => e.user.id == user.id
                      ? SearchUserItemModel(user: e.user, relation: 'PENDING_SENT')
                      : e)
                  .toList();
            });
            showUniToast(context, '好友申请已发给${user.nickname}。');
          }
          return true;
        } on ApiException catch (e) {
          if (mounted) {
            if (e.code == 20001 || e.code == 20002) {
              final nextRelation = e.code == 20001 ? 'FRIEND' : 'PENDING_SENT';
              setState(() {
                _users = _users
                    .map((u) => u.user.id == user.id
                        ? SearchUserItemModel(user: u.user, relation: nextRelation)
                        : u)
                    .toList();
              });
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

  void _switchTab(int next) {
    setState(() => _tab = next);
    if (_activeKeyword.isEmpty) return;
    if (next == 0 && _userKeywordLoaded != _activeKeyword) {
      _searchUsers(reset: true);
    } else if (next == 1 && _teamKeywordLoaded != _activeKeyword) {
      _searchTeams(reset: true);
    } else if (next == 2 && _tagKeywordLoaded != _activeKeyword) {
      _searchTags();
    }
  }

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
                  IconCircleButton('arrow-left-outline', onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: UniTextField(
                        controller: _q,
                        hint: '搜用户、队伍或标签',
                        prefixIcon: 'search-outline',
                        maxLength: 30,
                        textInputAction: TextInputAction.search,
                        onChanged: _onQueryChanged,
                        suffix: _q.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _q.clear();
                                  _onQueryChanged('');
                                },
                                icon: AppIcon('x-outline', size: 18, color: c.muted),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  UniButton(
                    '搜索',
                    small: true,
                    kind: UniButtonKind.soft,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    onTap: () => _triggerSearch(_q.text),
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
                for (final word in const ['摄影', '夜跑', '早市', '周末'])
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _applyWord(word),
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
              onChanged: _switchTab,
            ),
            const SizedBox(height: 12),
            if (_activeKeyword.isEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.lineStrong),
                ),
                child: Column(
                  children: [
                    AppIcon('search-outline', size: 32, color: c.muted),
                    const SizedBox(height: 8),
                    Text('输入关键词开始搜索', style: uiSans(size: 15, weight: FontWeight.w700, color: c.ink)),
                    const SizedBox(height: 4),
                    Text('可以搜昵称、学校、队伍标题或兴趣标签（1–30 字）。', textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted)),
                  ],
                ),
              )
            else if (_tab == 0)
              _userPanel(context)
            else if (_tab == 1)
              _teamPanel(context)
            else
              _tagPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _userPanel(BuildContext context) {
    final c = context.c;
    if (_userLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }
    if (_userError != null) {
      return _errorRow(c, _userError!, () => _searchUsers(reset: true));
    }
    if (_users.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('没有找到相关用户，换个词试试。', style: uiSans(size: 13, color: c.muted))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('找到 $_userTotal 位相关用户。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        for (final item in _users) ...[
          const SizedBox(height: 12),
          _userCard(context, item),
        ],
        if (_users.length < _userTotal) ...[
          const SizedBox(height: 16),
          Center(
            child: UniButton(
              _userLoadingMore ? '加载中…' : '加载更多（${_users.length} / $_userTotal）',
              kind: UniButtonKind.secondary,
              small: true,
              disabled: _userLoadingMore,
              onTap: () => _searchUsers(reset: false),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openProfile(int userId) async {
    await Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(userId));
    if (mounted && _activeKeyword.isNotEmpty) {
      _searchUsers(reset: true);
    }
  }

  Widget _userCard(BuildContext context, SearchUserItemModel item) {
    final c = context.c;
    final u = item.user;
    final facts = [u.metaSummary, u.roleSummary].where((e) => e.isNotEmpty).join(' · ');
    final tagLine = u.tags.map((t) => t.name).join(' · ');

    Widget? actionBtn;
    switch (item.relation) {
      case 'SELF':
        actionBtn = null;
      case 'FRIEND':
        actionBtn = const FriendStatusIconButton(status: FriendActionStatus.friend, size: 44);
      case 'PENDING_SENT':
      case 'PENDING_OUT':
        actionBtn = const FriendStatusIconButton(status: FriendActionStatus.pending, size: 44);
      case 'PENDING_RECEIVED':
      case 'PENDING_IN':
        actionBtn = UniButton(
          '待处理',
          small: true,
          kind: UniButtonKind.sun,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          onTap: () async {
            await Navigator.of(context).pushNamed('/friend-requests');
            if (mounted) _searchUsers(reset: true);
          },
        );
      default:
        actionBtn = UniButton(
          '加个好友',
          small: true,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          onTap: () => _sendFriend(item),
        );
    }

    return UniCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _openProfile(u.id),
                child: Avatar(avatarInitial(u.nickname), tone: avatarToneForId(u.id), size: 56, imageUrl: u.avatarUrl),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openProfile(u.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.nickname, style: uiSerif(size: 20, weight: FontWeight.w800, color: c.ink, height: 1.3, letterSpacing: -0.4)),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(facts, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                      ],
                    ],
                  ),
                ),
              ),
              if (actionBtn != null) ...[
                const SizedBox(width: 6),
                actionBtn,
              ],
            ],
          ),
          if (u.bio?.trim().isNotEmpty == true || u.currentStatus?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              (u.currentStatus?.trim().isNotEmpty == true ? u.currentStatus! : u.bio!).trim(),
              style: uiSans(size: 14, color: c.ink2, height: 1.65),
            ),
          ],
          if (tagLine.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(tagLine, style: uiSans(size: 13, color: c.muted, height: 1.5)),
          ],
          Row(
            children: [
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openProfile(u.id),
                child: SizedBox(
                  height: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('去看看 TA', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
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

  Widget _teamPanel(BuildContext context) {
    final c = context.c;
    if (_teamLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }
    if (_teamError != null) {
      return _errorRow(c, _teamError!, () => _searchTeams(reset: true));
    }
    if (_teams.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('没有找到相关队伍，换个词试试。', style: uiSans(size: 13, color: c.muted))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('找到 $_teamTotal 支相关队伍。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        const SizedBox(height: 12),
        UniListCard(
          children: [
            for (final t in _teams)
              InkWell(
                onTap: () => Navigator.of(context).pushNamed('/team-detail', arguments: TeamDetailArgs(t.id)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      _TeamThumb(t),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uiSans(size: 16, weight: FontWeight.w600, color: t.ended ? c.muted : c.ink, height: 1.45),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.metaSummary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uiSans(size: 13, color: c.muted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        t.ended ? '已结束' : (t.isFull ? '已满员' : '招募中'),
                        style: uiSans(size: 12, weight: FontWeight.w600, color: (t.ended || t.isFull) ? c.muted : c.sageInk, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (_teams.length < _teamTotal) ...[
          const SizedBox(height: 16),
          Center(
            child: UniButton(
              _teamLoadingMore ? '加载中…' : '加载更多（${_teams.length} / $_teamTotal）',
              kind: UniButtonKind.secondary,
              small: true,
              disabled: _teamLoadingMore,
              onTap: () => _searchTeams(reset: false),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tagPanel(BuildContext context) {
    final c = context.c;
    if (_tagLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }
    if (_tagError != null) {
      return _errorRow(c, _tagError!, _searchTags);
    }
    if (_tags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('没有找到相关标签，换个词试试。', style: uiSans(size: 13, color: c.muted))),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('从一个标签出发，看看谁和你有同样的兴趣。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        const SizedBox(height: 12),
        UniListCard(
          children: [
            for (final t in _tags)
              InkWell(
                onTap: () => Navigator.of(context).pushNamed(
                  '/tag-users',
                  arguments: TagUsersArgs(tagId: t.id, tagName: t.name),
                ),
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
                            Text(t.name, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                            const SizedBox(height: 2),
                            Text('${t.userCount} 位用户${t.isPreset ? ' · 预设标签' : ''}', style: uiSans(size: 13, color: c.muted, height: 1.5)),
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

  Widget _errorRow(UniColors c, String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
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
}

class _TeamThumb extends StatelessWidget {
  final TeamCardModel team;
  const _TeamThumb(this.team);
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final resolved = AppConfig.resolveMediaUrl(team.coverUrl);
    final label = team.title.trim().isNotEmpty ? team.title.trim().substring(0, 1) : '队';
    final kind = team.kindForThumb;
    final colors = kind == 'market'
        ? const [Color(0xFF2F5D50), Color(0xFFD4A14F)]
        : kind == 'run'
            ? const [Color(0xFF223F9B), Color(0xFF4F78F0)]
            : const [Color(0xFF5C5D84), Color(0xFFC18E78)];
    final fallback = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: team.ended ? c.surface3 : null,
        gradient: team.ended ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(label, style: uiSerif(size: 18, weight: FontWeight.w800, color: team.ended ? c.muted : const Color(0xFFFFF9ED), height: 1)),
    );
    if (resolved.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Image.network(
        resolved,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
