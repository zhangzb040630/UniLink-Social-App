import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/user/models/user_models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FriendPickerScreen extends ConsumerStatefulWidget {
  const FriendPickerScreen({super.key});
  @override
  ConsumerState<FriendPickerScreen> createState() => _FriendPickerScreenState();
}

class _FriendPickerScreenState extends ConsumerState<FriendPickerScreen> {
  final _search = TextEditingController();
  final Set<int> _pickedIds = {};
  List<UserCardModel> _friends = const [];
  bool _initialized = false;
  bool _loading = true;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is FriendPickerArgs) {
        _pickedIds.addAll(args.initialSelectedIds);
      }
      _load();
    }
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
      final list = await ref.read(friendRepositoryProvider).listFriends();
      if (!mounted) return;
      setState(() {
        _friends = list;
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

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _search.text.trim().toLowerCase();
    final list = _friends.where((f) {
      if (q.isEmpty) return true;
      return f.nickname.toLowerCase().contains(q) ||
          f.briefSubtitle.toLowerCase().contains(q) ||
          f.tags.any((t) => t.name.toLowerCase().contains(q));
    }).toList();

    return UniScaffold(
      homeBar: false,
      bottom: Container(
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
        padding: const EdgeInsets.only(top: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 50,
                child: UniButton(
                  '确定（已选 ${_pickedIds.length} 位）',
                  block: true,
                  trailingIcon: 'check-outline',
                  disabled: _pickedIds.isEmpty,
                  onTap: () {
                    final selected = _friends.where((f) => _pickedIds.contains(f.id)).toList();
                    Navigator.of(context).pop(selected);
                  },
                ),
              ),
            ),
            const UniBottomSafeGap(),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '选择好友', onBack: () => Navigator.of(context).maybePop()),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('选中的好友才可以看到这条动态。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UniTextField(controller: _search, hint: '搜昵称、学校或标签', prefixIcon: 'search-outline', onChanged: (_) => setState(() {})),
            ),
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
                  for (final f in list)
                    InkWell(
                      onTap: () => setState(() {
                        if (_pickedIds.contains(f.id)) {
                          _pickedIds.remove(f.id);
                        } else {
                          _pickedIds.add(f.id);
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 68),
                          child: Row(
                            children: [
                              Container(
                                width: 23,
                                height: 23,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _pickedIds.contains(f.id) ? c.primary : c.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _pickedIds.contains(f.id) ? c.primary : c.lineStrong, width: 1.5),
                                ),
                                child: _pickedIds.contains(f.id) ? AppIcon('check-outline', size: 16, color: c.primaryInk) : null,
                              ),
                              const SizedBox(width: 9),
                              Avatar(avatarInitial(f.nickname), tone: avatarToneForId(f.id), size: 40, imageUrl: f.avatarUrl),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(f.nickname, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                                    const SizedBox(height: 2),
                                    Text(f.briefSubtitle.isNotEmpty ? f.briefSubtitle : 'UniLink 好友', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              )
            else
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: c.lineStrong)),
                child: Text(
                  _friends.isEmpty ? '暂时没有好友可选。' : '没有找到这位朋友，换个关键词试试。',
                  textAlign: TextAlign.center,
                  style: uiSans(size: 13, color: c.muted, height: 1.6),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
