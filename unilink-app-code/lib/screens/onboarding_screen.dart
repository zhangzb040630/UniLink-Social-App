import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/providers/session_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final Set<int> _selectedIds = {};
  final List<String> _customTags = [];
  final _customInput = TextEditingController();
  final _status = TextEditingController();

  List<TagModel> _allTags = const [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  static const _groupMeta = [
    ('INTEREST', '兴趣', '你愿意花时间的事'),
    ('IDENTITY', '身份', '现在的你'),
    ('GOAL', '此刻想要', '想遇见怎样的搭子'),
    ('CUSTOM', '大家也在用', '来自会客厅的自定义标签'),
  ];

  int get _selectedCount => _selectedIds.length + _customTags.length;

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  @override
  void dispose() {
    _customInput.dispose();
    _status.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tags = await ref.read(authRepositoryProvider).listTags();
      if (!mounted) return;
      setState(() {
        _allTags = tags;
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
        _error = '加载标签库失败，请检查网络连接。';
        _loading = false;
      });
    }
  }

  void _toggleTag(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        if (_selectedCount >= 5) {
          showUniToast(context, '最多先选 5 个标签，留点空间慢慢认识。');
          return;
        }
        _selectedIds.add(id);
      }
    });
  }

  void _addCustomTag() {
    final name = _customInput.text.trim();
    if (name.length < 2 || name.length > 10) {
      showUniToast(context, '自定义标签需为 2–10 个字。');
      return;
    }
    if (_customTags.contains(name)) {
      showUniToast(context, '已添加过这个标签。');
      return;
    }
    final existingPreset = _allTags.where((t) => t.name == name).firstOrNull;
    if (existingPreset != null) {
      if (!_selectedIds.contains(existingPreset.id)) {
        _toggleTag(existingPreset.id);
      }
      _customInput.clear();
      return;
    }
    if (_selectedCount >= 5) {
      showUniToast(context, '最多先选 5 个标签，留点空间慢慢认识。');
      return;
    }
    setState(() {
      _customTags.add(name);
      _customInput.clear();
    });
  }

  Future<void> _next() async {
    if (_submitting) return;
    if (_selectedCount < 3 || _selectedCount > 5) {
      showUniToast(context, '请选择 3–5 个标签，之后随时可以改。');
      return;
    }
    final statusText = _status.text.trim();
    if (statusText.isEmpty) {
      showUniToast(context, '写一句此刻的状态，更容易被同频的人看见。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(sessionProvider.notifier).completeOnboarding(
            tagIds: _selectedIds.toList(),
            customTags: _customTags,
            currentStatus: statusText,
          );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/plaza', (_) => false);
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '保存失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final groups = <({String title, String sub, List<TagModel> tags})>[];
    for (final meta in _groupMeta) {
      final list = _allTags.where((t) => t.category == meta.$1).toList();
      if (list.isNotEmpty) {
        groups.add((title: meta.$2, sub: meta.$3, tags: list));
      }
    }

    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            const Kicker('STEP 01 / 02 · 先认识一下'),
            Text(
              '先让大家认识你，\n一点点就好。',
              style: uiSerif(
                size: 28,
                weight: FontWeight.w800,
                color: c.ink,
                height: 1.22,
                letterSpacing: -0.84,
              ),
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _bar(c.primary)),
                      const SizedBox(width: 5),
                      Expanded(child: _bar(c.lineStrong)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '01 / 02',
                  style: uiSans(
                    size: 12,
                    weight: FontWeight.w700,
                    color: c.muted,
                    height: 1.4,
                    letterSpacing: 0.72,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              '先选 3–5 个标签，再写一句此刻的状态。不用完整，真实就好。',
              style: uiSans(size: 13, color: c.ink2, height: 1.7),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '已经选好这些标签',
                      style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$_selectedCount',
                          style: uiSans(size: 18, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.25),
                        ),
                        TextSpan(
                          text: ' / 5',
                          style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(_error!, textAlign: TextAlign.center, style: uiSans(size: 13, color: c.danger, height: 1.6)),
                    const SizedBox(height: 12),
                    UniButton('重新加载标签', kind: UniButtonKind.secondary, onTap: _loadTags),
                  ],
                ),
              )
            else ...[
              for (final g in groups) ...[
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(g.title, style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.5)),
                    const Spacer(),
                    Text(g.sub, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in g.tags)
                      FilterPill(
                        tag.name,
                        selectable: true,
                        active: _selectedIds.contains(tag.id),
                        onTap: () => _toggleTag(tag.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              const FieldLabel('自定义标签', hint: '· 选填，2–10 字'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: UniTextField(
                      controller: _customInput,
                      hint: '例如：夜跑搭子',
                      maxLength: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  UniButton('添加', kind: UniButtonKind.secondary, onTap: _addCustomTag),
                ],
              ),
              if (_customTags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in _customTags)
                      FilterPill(
                        '$name ×',
                        selectable: true,
                        active: true,
                        onTap: () => setState(() => _customTags.remove(name)),
                      ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 22),
            const FieldLabel('此刻的状态'),
            const SizedBox(height: 8),
            UniTextField(
              controller: _status,
              hint: '比如：今晚想沿西湖跑 5 公里，有人一起吗？',
              minLines: 3,
              maxLines: 5,
              maxLength: 50,
            ),
            const SizedBox(height: 7),
            Text('一句话就够，之后随时可以改。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: UniButton(
                _submitting ? '正在保存…' : '进广场看看',
                block: true,
                disabled: _submitting || _loading,
                trailingIcon: _submitting ? null : 'arrow-right-outline',
                onTap: _next,
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '三个标签就能开始，之后还能慢慢补充。',
                style: uiSans(size: 12, color: c.muted, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(Color color) => Container(
        height: 5,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
      );
}
