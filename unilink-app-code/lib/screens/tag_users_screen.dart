import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TagUsersScreen extends ConsumerStatefulWidget {
  const TagUsersScreen({super.key});
  @override
  ConsumerState<TagUsersScreen> createState() => _TagUsersScreenState();
}

class _TagUsersScreenState extends ConsumerState<TagUsersScreen> {
  static const _pageSize = 20;

  TagUsersArgs? _args;
  bool _initialized = false;
  List<UserCardModel> _people = const [];
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  final Set<int> _sentIds = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is TagUsersArgs) {
        _args = args;
        _load(reset: true);
      } else {
        _loading = false;
        _error = '未指定要查看的标签。';
      }
    }
  }

  Future<void> _load({required bool reset}) async {
    final args = _args;
    if (args == null) return;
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
      final page = await ref.read(userRepositoryProvider).listUsersByTag(
            args.tagId,
            page: targetPage,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _people = reset ? page.list : [..._people, ...page.list];
        _page = targetPage;
        _total = page.total;
        _loading = false;
        _loadingMore = false;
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
          _error = '加载标签用户失败，请重试。';
          _loading = false;
          _loadingMore = false;
        });
      } else {
        setState(() => _loadingMore = false);
        showUniToast(context, '加载更多失败，请重试。');
      }
    }
  }

  void _sendFriend(UserCardModel p, String tagName) {
    showFriendRequestSheet(
      context,
      p.nickname,
      hint: '比如：看到你也喜欢#$tagName，交个朋友吧？',
      onSubmit: (msg) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(p.id, message: msg);
          if (mounted) {
            setState(() => _sentIds.add(p.id));
            showUniToast(context, '好友申请已发给${p.nickname}。');
          }
          return true;
        } on ApiException catch (e) {
          if (mounted) showUniToast(context, e.message);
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
    final tagName = _args?.tagName ?? '标签';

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
              TopNav(title: '标签', onBack: () => Navigator.of(context).maybePop()),
              Container(
                margin: const EdgeInsets.only(top: 2, bottom: 11),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(24)),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.sun, borderRadius: BorderRadius.circular(18)),
                      child: Text('#', style: uiSerif(size: 28, weight: FontWeight.w800, color: c.sunInk, height: 1)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tagName, style: uiSerif(size: 26, weight: FontWeight.w800, color: c.ink, height: 1.25, letterSpacing: -0.52)),
                          const SizedBox(height: 3),
                          Text('$_total 位正在用这个标签的人', style: uiSans(size: 13, color: c.ink2, height: 1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text('喜欢同一件事的人，都在这里。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Center(
                  child: Column(
                    children: [
                      Text(_error!, style: uiSans(size: 13, color: c.danger)),
                      const SizedBox(height: 10),
                      UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: () => _load(reset: true)),
                    ],
                  ),
                )
              else if (_people.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Text('暂时还没有人使用 #$tagName。', textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted)),
                )
              else ...[
                for (var i = 0; i < _people.length; i++) ...[
                  if (i > 0) const SizedBox(height: 18),
                  _card(context, _people[i], tagName),
                ],
                const SizedBox(height: 18),
                if (_people.length < _total)
                  Center(
                    child: UniButton(
                      _loadingMore ? '加载中…' : '加载更多（${_people.length} / $_total）',
                      kind: UniButtonKind.secondary,
                      small: true,
                      disabled: _loadingMore,
                      onTap: () => _load(reset: false),
                    ),
                  )
                else
                  Center(child: Text('这些人都用了 #$tagName。想认识谁，就轻轻举个手。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, UserCardModel p, String tagName) {
    final c = context.c;
    final sent = _sentIds.contains(p.id);
    final facts = [p.metaSummary, p.roleSummary].where((e) => e.isNotEmpty).join(' · ');
    final statusText = (p.currentStatus?.trim().isNotEmpty == true)
        ? '“${p.currentStatus!.trim()}”'
        : (p.bio?.trim().isNotEmpty == true ? p.bio!.trim() : '');

    return UniCard(
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 15),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(p.id)),
                child: Avatar(avatarInitial(p.nickname), tone: avatarToneForId(p.id), size: 56, imageUrl: p.avatarUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(p.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.nickname, style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.3, letterSpacing: -0.44)),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(facts, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                      ],
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(4, -3),
                child: IconCircleButton(
                  sent ? 'check-outline' : 'user-plus-outline',
                  background: sent ? c.sageSoft : c.primarySoft,
                  borderColor: Colors.transparent,
                  color: sent ? c.sageInk : c.primarySoftInk,
                  onTap: sent ? null : () => _sendFriend(p, tagName),
                ),
              ),
            ],
          ),
          if (statusText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(statusText, style: uiSans(size: 15, color: c.ink, height: 1.65)),
          ],
          if (p.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var k = 0; k < p.tags.length && k < 6; k++)
                  UniTag(
                    '#${p.tags[k].name}',
                    kind: p.tags[k].name == tagName
                        ? UniTagKind.solidPrimary
                        : (k == 2 ? UniTagKind.sun : UniTagKind.neutral),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
