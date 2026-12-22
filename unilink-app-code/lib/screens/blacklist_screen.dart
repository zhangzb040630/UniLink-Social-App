import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/models/friend_models.dart';
import '../features/friend/providers/friend_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class BlacklistScreen extends ConsumerStatefulWidget {
  const BlacklistScreen({super.key});
  @override
  ConsumerState<BlacklistScreen> createState() => _BlacklistScreenState();
}

class _BlacklistScreenState extends ConsumerState<BlacklistScreen> {
  List<BlockItemModel> _blocked = const [];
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
      final list = await ref.read(friendRepositoryProvider).listBlocks();
      if (!mounted) return;
      setState(() {
        _blocked = list;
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
        _error = '加载黑名单失败，请重试。';
        _loading = false;
      });
    }
  }

  void _confirm(BlockItemModel item) {
    final name = item.user.nickname;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '解除对 $name 的拉黑？',
            subtitle: '解除后，对方会重新出现在广场和搜索里，也可以再给你发消息。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('先不解除', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('解除拉黑', onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    await ref.read(friendRepositoryProvider).unblockUser(item.user.id);
                    if (!mounted) return;
                    setState(() => _blocked = _blocked.where((e) => e.user.id != item.user.id).toList());
                    showUniToast(context, '已解除对$name的拉黑。');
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
              TopNav(title: '黑名单', onBack: () => Navigator.of(context).maybePop()),
              NoticeBox(
                icon: 'shield-check-outline',
                child: Text.rich(
                  TextSpan(
                    style: uiSans(size: 13, color: c.ink2, height: 1.65),
                    children: [
                      TextSpan(text: '保护你的边界。', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.65)),
                      const TextSpan(text: ' 被拉黑的人不会出现在广场、推荐和搜索里，也无法再给你发消息。'),
                    ],
                  ),
                ),
              ),
              SectionTitle(
                '已拉黑的人',
                trailing: Text('${_blocked.length} 位', style: uiSans(size: 13, color: c.muted, height: 1.6)),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 42),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error!, style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 10),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: _load),
                      ],
                    ),
                  ),
                )
              else if (_blocked.isNotEmpty)
                UniListCard(
                  children: [
                    for (final b in _blocked)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 13, 12),
                        child: Row(
                          children: [
                            Avatar(
                              avatarInitial(b.user.nickname),
                              tone: avatarToneForId(b.user.id),
                              size: 42,
                              imageUrl: b.user.avatarUrl,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.user.nickname, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${b.user.metaSummary.isNotEmpty ? '${b.user.metaSummary} · ' : ''}拉黑于 ${formatMonthDay(b.blockedAt)}',
                                    style: uiSans(size: 12, color: c.muted, height: 1.55),
                                  ),
                                ],
                              ),
                            ),
                            UniButton(
                              '解除拉黑',
                              kind: UniButtonKind.secondary,
                              small: true,
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                              onTap: () => _confirm(b),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Column(
                    children: [
                      AppIcon('shield-check-outline', size: 34, color: c.sage),
                      const SizedBox(height: 6),
                      Text('黑名单为空', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.7)),
                      const SizedBox(height: 2),
                      Text('没有需要挡在门外的人，会客厅很清爽。', textAlign: TextAlign.center, style: uiSans(size: 14, color: c.muted, height: 1.7)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
