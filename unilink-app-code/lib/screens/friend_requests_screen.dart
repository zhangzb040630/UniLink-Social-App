import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/models/friend_models.dart';
import '../features/friend/providers/friend_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FriendRequestsScreen extends ConsumerStatefulWidget {
  const FriendRequestsScreen({super.key});
  @override
  ConsumerState<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends ConsumerState<FriendRequestsScreen> {
  int _tab = 0;
  List<FriendRequestModel> _received = const [];
  List<FriendRequestModel> _sent = const [];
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
        ref.read(friendRepositoryProvider).listRequests(type: 'received'),
        ref.read(friendRepositoryProvider).listRequests(type: 'sent'),
      ]);
      if (!mounted) return;
      setState(() {
        _received = results[0].list;
        _sent = results[1].list;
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
        _error = '加载申请列表失败，请重试。';
        _loading = false;
      });
    }
  }

  Future<void> _handle(Future<void> Function() action, String okMsg) async {
    try {
      await action();
      if (!mounted) return;
      showUniToast(context, okMsg);
      await _load();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pendingReceived = _received.where((r) => r.isPending).length;
    return UniScaffold(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(title: '好友申请', onBack: () => Navigator.of(context).maybePop()),
              SegmentedTabs(
                labels: const ['收到的', '发出的'],
                counts: [pendingReceived, _sent.length],
                selected: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              const SizedBox(height: 12),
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
                _receivedPanel(context)
              else
                _sentPanel(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receivedPanel(BuildContext context) {
    final c = context.c;
    if (_received.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Center(child: Text('暂时没有收到好友申请。', style: uiSans(size: 14, color: c.muted))),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < _received.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _receivedCard(context, _received[i]),
        ],
        const SizedBox(height: 16),
        Text('同意后，你们会出现在彼此的好友列表里，也可以自由聊天。', textAlign: TextAlign.center, style: uiSans(size: 12, color: c.muted, height: 1.65)),
      ],
    );
  }

  Widget _receivedCard(BuildContext context, FriendRequestModel r) {
    final c = context.c;
    final subParts = <String>[
      if (r.user.metaSummary.isNotEmpty) r.user.metaSummary,
      if (r.createdAt != null) formatRelativeTime(r.createdAt),
    ];
    final msg = (r.message != null && r.message!.trim().isNotEmpty)
        ? '“${r.message!.trim()}”'
        : '想加你为好友，打个招呼吧。';
    return UniCard(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(r.user.id)),
            child: Row(
              children: [
                Avatar(avatarInitial(r.user.nickname), tone: avatarToneForId(r.user.id), size: 44, imageUrl: r.user.avatarUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.user.nickname, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                      const SizedBox(height: 2),
                      Text(subParts.join(' · '), style: uiSans(size: 13, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
            child: Text(msg, style: uiSans(size: 14, color: c.ink, height: 1.7)),
          ),
          const SizedBox(height: 11),
          if (r.isPending)
            Row(
              children: [
                Expanded(
                  child: UniButton(
                    '同意',
                    kind: UniButtonKind.soft,
                    small: true,
                    onTap: () => _handle(
                      () => ref.read(friendRepositoryProvider).acceptRequest(r.id),
                      '已同意 ${r.user.nickname} 的好友申请。',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: UniButton(
                    '婉拒',
                    kind: UniButtonKind.secondary,
                    small: true,
                    onTap: () => _handle(
                      () => ref.read(friendRepositoryProvider).rejectRequest(r.id),
                      '已婉拒申请。',
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  r.isAccepted
                      ? '已同意，现在可以一起聊天了'
                      : r.isRejected
                          ? '已婉拒'
                          : '对方已撤回',
                  style: uiSans(
                    size: 13,
                    weight: FontWeight.w700,
                    color: r.isAccepted ? c.sageInk : c.muted,
                    height: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sentPanel(BuildContext context) {
    final c = context.c;
    if (_sent.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Center(child: Text('还没有发出过好友申请。', style: uiSans(size: 14, color: c.muted))),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < _sent.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _sentCard(context, _sent[i]),
        ],
        const SizedBox(height: 16),
        Text('对方同意后，就可以自由聊天，不再受陌生人消息额度限制。', textAlign: TextAlign.center, style: uiSans(size: 12, color: c.muted, height: 1.65)),
      ],
    );
  }

  Widget _sentCard(BuildContext context, FriendRequestModel r) {
    final c = context.c;
    final subParts = <String>[
      if (r.user.metaSummary.isNotEmpty) r.user.metaSummary,
      if (r.createdAt != null) formatRelativeTime(r.createdAt),
    ];
    final msg = (r.message != null && r.message!.trim().isNotEmpty)
        ? '“${r.message!.trim()}”'
        : '打个招呼，希望能认识你。';
    final statusText = r.isAccepted
        ? '已同意'
        : r.isRejected
            ? '已婉拒'
            : r.isCancelled
                ? '已撤回'
                : '等待回应';
    final kind = r.isAccepted
        ? UniTagKind.sage
        : r.isPending
            ? UniTagKind.sun
            : UniTagKind.neutral;

    return UniCard(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(avatarInitial(r.user.nickname), tone: avatarToneForId(r.user.id), size: 44, imageUrl: r.user.avatarUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.user.nickname, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                    const SizedBox(height: 2),
                    Text(subParts.join(' · '), style: uiSans(size: 13, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              UniTag(statusText, kind: kind),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
            child: Text(msg, style: uiSans(size: 14, color: c.ink, height: 1.7)),
          ),
          const SizedBox(height: 11),
          if (r.isAccepted)
            UniButton(
              '去聊天',
              kind: UniButtonKind.soft,
              small: true,
              block: true,
              onTap: () => Navigator.of(context).pushNamed(
                '/chat',
                arguments: ChatArgs(
                  peerUserId: r.user.id,
                  peerName: r.user.nickname,
                  peerAvatarUrl: r.user.avatarUrl,
                  isFriend: true,
                ),
              ),
            )
          else if (r.isPending)
            UniButton(
              '撤回申请',
              kind: UniButtonKind.secondary,
              small: true,
              block: true,
              onTap: () => _handle(
                () => ref.read(friendRepositoryProvider).cancelRequest(r.id),
                '已撤回好友申请。',
              ),
            )
          else
            SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(r.isRejected ? '对方婉拒了申请' : '申请已撤回', style: uiSans(size: 13, color: c.muted, height: 1.5)),
              ),
            ),
        ],
      ),
    );
  }
}
