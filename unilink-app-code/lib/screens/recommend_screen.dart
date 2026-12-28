import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class RecommendScreen extends ConsumerStatefulWidget {
  const RecommendScreen({super.key});
  @override
  ConsumerState<RecommendScreen> createState() => _RecommendScreenState();
}

class _RecommendScreenState extends ConsumerState<RecommendScreen> {
  RecommendResponseModel? _response;
  bool _loading = true;
  String? _error;
  final Set<int> _friendIds = {};
  final Set<int> _sentIds = {};

  @override
  void initState() {
    super.initState();
    _load(refresh: false);
    _loadFriendStates();
  }

  Future<void> _loadFriendStates() async {
    try {
      final states = await loadFriendRelationSets(ref.read(friendRepositoryProvider));
      if (!mounted) return;
      setState(() {
        _friendIds
          ..clear()
          ..addAll(states.friendIds);
        _sentIds
          ..clear()
          ..addAll(states.sentIds);
      });
    } catch (_) {
      // 好友关系加载失败不影响推荐主列表显示。
    }
  }

  Future<void> _openProfile(int userId) async {
    await Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(userId));
    if (mounted) _loadFriendStates();
  }

  Future<void> _load({required bool refresh}) async {
    if (!refresh) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await ref.read(userRepositoryProvider).getRecommendations(refresh: refresh);
      if (!mounted) return;
      setState(() {
        _response = res;
        _loading = false;
        _error = null;
      });
      if (refresh) {
        showUniToast(context, '已为你更新推荐列表。');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (refresh && _response != null) {
        showUniToast(context, e.message);
      } else {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      if (refresh && _response != null) {
        showUniToast(context, '刷新推荐失败，请稍后重试。');
      } else {
        setState(() {
          _error = '加载推荐失败，请重试。';
          _loading = false;
        });
      }
    }
  }

  void _sendFriend(UserCardModel user) {
    showFriendRequestSheet(
      context,
      user.nickname,
      hint: '比如：我们有不少共同兴趣，认识一下吧？',
      onSubmit: (msg) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(user.id, message: msg);
          if (mounted) {
            setState(() => _sentIds.add(user.id));
            showUniToast(context, '好友申请已发给${user.nickname}。');
          }
          return true;
        } on ApiException catch (e) {
          if (mounted) {
            if (e.code == 20001) {
              setState(() => _friendIds.add(user.id));
            } else if (e.code == 20002) {
              setState(() => _sentIds.add(user.id));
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

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final me = ref.watch(sessionProvider).user;
    final myTags = me?.profile.tags ?? const [];
    final myTagNames = myTags.take(3).map((t) => t.name).join(' · ');
    final recs = _response?.list ?? const <RecommendItemModel>[];

    return MainScaffold(
      active: 'recommend',
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: () => Future.wait([_load(refresh: true), _loadFriendStates()]),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(kicker: '为你推荐 · 慢慢认识', title: '可能和你同频的人'),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  await Navigator.of(context).pushNamed('/edit-profile');
                  if (mounted) _load(refresh: true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    children: [
                      Avatar(
                        avatarInitial(me?.displayName),
                        tone: me == null ? 'sun' : avatarToneForId(me.id),
                        size: 28,
                        imageUrl: me?.profile.avatarUrl,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('你的同频线索', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                            const SizedBox(height: 1),
                            Text(
                              myTagNames.isNotEmpty ? myTagNames : '点击去添加兴趣标签',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uiSans(size: 13, color: c.ink2, height: 1.55),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniTag('${myTags.length} 个标签', kind: UniTagKind.sun),
                    ],
                  ),
                ),
              ),
              if (_response?.needMoreTags == true) ...[
                const SizedBox(height: 12),
                NoticeBox(
                  icon: 'bulb-outline',
                  kind: UniTagKind.sun,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _response?.hint?.trim().isNotEmpty == true
                            ? _response!.hint!.trim()
                            : '再补充几个兴趣标签，能让推荐更合拍。',
                        style: uiSans(size: 13, color: c.ink, height: 1.55),
                      ),
                      const SizedBox(height: 8),
                      UniButton(
                        '去完善标签',
                        kind: UniButtonKind.secondary,
                        small: true,
                        onTap: () async {
                          await Navigator.of(context).pushNamed('/edit-profile');
                          if (mounted) _load(refresh: true);
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error!, style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 10),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: () => _load(refresh: false)),
                      ],
                    ),
                  ),
                )
              else if (recs.isEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Column(
                    children: [
                      AppIcon('compass-outline', size: 34, color: c.muted),
                      const SizedBox(height: 8),
                      Text('暂时没有新推荐', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink)),
                      const SizedBox(height: 4),
                      Text('下拉刷新试试，或者去广场自己逛逛。', textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted)),
                      const SizedBox(height: 12),
                      UniButton('去广场看看', kind: UniButtonKind.soft, small: true, onTap: () => switchMainTab(context, 'plaza')),
                    ],
                  ),
                )
              else ...[
                SizedBox(
                  height: 34,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('今天先给你挑的人', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                        ),
                        Text('${recs.length} 位', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ),
                  ),
                ),
                for (var i = 0; i < recs.length; i++) ...[
                  SizedBox(height: i == 0 ? 10 : 24),
                  _card(context, recs[i], i),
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
                            onTap: () => switchMainTab(context, 'plaza'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Text('去广场自己逛逛', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.7)),
                            ),
                          ),
                        ),
                        const TextSpan(text: '。\n推荐只会看标签与同城线索，不替你做决定。'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, RecommendItemModel item, int index) {
    final c = context.c;
    final u = item.user;
    final isFriend = _friendIds.contains(u.id);
    final sent = _sentIds.contains(u.id);
    final meta = [u.metaSummary, u.roleSummary].where((e) => e.isNotEmpty).join(' · ');
    final interests = u.tags.take(4).map((t) => t.name).join(' · ');
    final reasonText = item.reasons.isNotEmpty
        ? item.reasons.join('；')
        : (u.currentStatus?.trim().isNotEmpty == true ? u.currentStatus!.trim() : '你们可能有不少共同话题。');

    return StickyCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      variant: index,
      tapeWidth: 56,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openProfile(u.id),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Avatar(avatarInitial(u.nickname), tone: avatarToneForId(u.id), size: 56, imageUrl: u.avatarUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.nickname,
                        style: uiSerif(
                          size: 22,
                          weight: FontWeight.w800,
                          color: c.ink,
                          height: 1.3,
                          letterSpacing: -0.44,
                        ),
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(meta, style: uiSans(size: 12, color: c.ink2, height: 1.55)),
                      ],
                      if (interests.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(interests, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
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
                    Text(
                      '为什么推荐给你',
                      style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.45),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(reasonText, style: uiSans(size: 15, color: c.ink, height: 1.65)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (isFriend || sent)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: UniButton(
                      isFriend ? '私聊' : '先私聊',
                      icon: 'message-outline',
                      kind: isFriend ? UniButtonKind.soft : UniButtonKind.ghost,
                      small: true,
                      block: true,
                      onTap: () => Navigator.of(context).pushNamed(
                        '/chat',
                        arguments: ChatArgs(
                          peerUserId: u.id,
                          peerName: u.nickname,
                          peerAvatarUrl: u.avatarUrl,
                          isFriend: isFriend,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FriendStatusIconButton(
                  status: isFriend ? FriendActionStatus.friend : FriendActionStatus.pending,
                  size: 46,
                ),
              ],
            )
          else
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
                      onTap: () => Navigator.of(context).pushNamed(
                        '/chat',
                        arguments: ChatArgs(
                          peerUserId: u.id,
                          peerName: u.nickname,
                          peerAvatarUrl: u.avatarUrl,
                          isFriend: false,
                        ),
                      ),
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
                      kind: UniButtonKind.primary,
                      small: true,
                      block: true,
                      onTap: () => _sendFriend(u),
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
