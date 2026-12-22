import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/models/friend_models.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/user/models/user_models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});
  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  final _search = TextEditingController();
  List<UserCardModel> _friends = const [];
  int _pendingCount = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ref.read(friendRepositoryProvider).listFriends(),
        ref.read(friendRepositoryProvider).listRequests(type: 'received', page: 1, pageSize: 50),
      ]);
      if (!mounted) return;
      final friends = results[0] as List<UserCardModel>;
      final reqPage = results[1] as dynamic;
      final pending = (reqPage.list as List<FriendRequestModel>).where((r) => r.isPending).length;
      setState(() {
        _friends = friends;
        _pendingCount = pending;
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
        _error = '加载好友列表失败，请重试。';
        _loading = false;
      });
    }
  }

  void _confirmDelete(UserCardModel friend) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '删除好友 ${friend.nickname}？',
            subtitle: '会静默解除好友关系，对方不会收到通知。',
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
                    await ref.read(friendRepositoryProvider).deleteFriend(friend.id);
                    if (!mounted) return;
                    setState(() => _friends = _friends.where((e) => e.id != friend.id).toList());
                    showUniToast(context, '已删除好友 ${friend.nickname}。');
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
    final q = _search.text.trim().toLowerCase();
    final list = _friends.where((f) {
      if (q.isEmpty) return true;
      return f.nickname.toLowerCase().contains(q) ||
          f.briefSubtitle.toLowerCase().contains(q) ||
          (f.school ?? '').toLowerCase().contains(q) ||
          f.tags.any((t) => t.name.toLowerCase().contains(q));
    }).toList();

    return UniScaffold(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(title: '好友', onBack: () => Navigator.of(context).maybePop()),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: UniTextField(
                  controller: _search,
                  hint: '搜昵称、学校或标签',
                  prefixIcon: 'search-outline',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Material(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await Navigator.of(context).pushNamed('/friend-requests');
                    if (mounted) _load();
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 68),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(13)),
                          child: AppIcon('user-check-outline', size: 21, color: c.primarySoftInk),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('好友申请', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                              const SizedBox(height: 2),
                              Text(
                                _pendingCount > 0 ? '$_pendingCount 条新申请，等你回应' : '暂无待处理申请',
                                style: uiSans(size: 12, color: c.primarySoftInk, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                        if (_pendingCount > 0) ...[
                          Container(
                            constraints: const BoxConstraints(minWidth: 22),
                            height: 22,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: c.coral, borderRadius: BorderRadius.circular(999)),
                            child: Text('$_pendingCount', style: uiSans(size: 12, weight: FontWeight.w800, color: c.sunInk, height: 1)),
                          ),
                          const SizedBox(width: 6),
                        ],
                        AppIcon('chevron-right-outline', size: 20, color: c.primarySoftInk),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SectionTitle('我的好友', trailing: Text('${_friends.length} 位', style: uiSans(size: 13, color: c.muted, height: 1.6))),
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
              else if (list.isNotEmpty)
                UniListCard(
                  children: [
                    for (final f in list) _friendRow(context, f),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: c.lineStrong)),
                  child: Text(
                    _friends.isEmpty ? '还没有好友，去广场打个招呼吧。' : '没有找到这位朋友，换个关键词试试。',
                    textAlign: TextAlign.center,
                    style: uiSans(size: 13, color: c.muted, height: 1.6),
                  ),
                ),
              const SizedBox(height: 18),
              Center(child: Text('点头像可以看看主页，长按可移除好友。', style: uiSans(size: 12, color: c.muted, height: 1.65))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _friendRow(BuildContext context, UserCardModel f) {
    final c = context.c;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(f.id)),
                onLongPress: () => _confirmDelete(f),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        children: [
                          Avatar(
                            avatarInitial(f.nickname),
                            tone: avatarToneForId(f.id),
                            size: 40,
                            imageUrl: f.avatarUrl,
                          ),
                          if (f.online)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: c.sage,
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: c.surface, spreadRadius: 2)],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.nickname, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                          const SizedBox(height: 2),
                          Text(
                            f.briefSubtitle.isNotEmpty ? f.briefSubtitle : 'UniLink 用户',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uiSans(size: 12, color: c.muted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.of(context).pushNamed(
                '/chat',
                arguments: ChatArgs(
                  peerUserId: f.id,
                  peerName: f.nickname,
                  peerAvatarUrl: f.avatarUrl,
                  isFriend: true,
                ),
              ),
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Center(
                    child: Text('发消息', style: uiSans(size: 12, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
