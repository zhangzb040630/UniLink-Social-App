import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminTagsScreen extends StatefulWidget {
  const AdminTagsScreen({super.key});
  @override
  State<AdminTagsScreen> createState() => _AdminTagsScreenState();
}

class _AdminTagsScreenState extends State<AdminTagsScreen> {
  List<AdminTagItem> _tags = const [];
  int _total = 0;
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
      final page = await adminStore.api.listTags(onlyCustom: true, page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _tags = page.list;
        _total = page.total;
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '加载标签列表失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  Future<void> _delete(AdminTagItem t) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '标签管理 / 删除',
      title: '删除 #${t.name} ？',
      sub: '删除后，App 端会立即移除此标签及其用户关联；这个操作不能撤销。',
      confirmLabel: '删除标签',
    );
    if (!ok || !mounted) return;
    try {
      await adminStore.api.deleteTag(t.id);
      if (!mounted) return;
      showAdminToast(context, '已删除 #${t.name}。');
      await _load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = _tags.map((t) {
      return [
        Text('#${t.name}', style: uiSerif(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45, letterSpacing: -0.16)),
        Row(
          children: [
            AdminAvatar(avatarChar(t.creatorDisplay), tone: avatarToneForId(t.createdBy ?? t.id)),
            const SizedBox(width: 9),
            Flexible(child: Text(t.creatorDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55))),
          ],
        ),
        Text('${t.userCount} 人', style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Text(formatAdminDate(t.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('删除', kind: AdminButtonKind.dangerSoft, small: true, onTap: () => _delete(t)),
          ],
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/tags',
      crumb: '标签管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHead(
            eyebrow: 'TAGS · 会客厅里的小纸条',
            title: '标签管理',
            sub: '自定义标签像会客厅里的小纸条，不合适时可以轻轻拿走。删除后，App 端会立即生效。',
            actions: AdminButton('刷新', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: _load),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AdminIcon('shield-check-outline', size: 18, color: c.sage),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: uiSans(size: 12, color: c.muted, height: 1.65),
                      children: [
                        TextSpan(text: '内置标签不可删除。', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.65)),
                        const TextSpan(text: ' 这里只处理用户创建的自定义标签；删除后将级联解除用户关联且不可恢复。'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(_error!, style: uiSans(size: 13, color: c.danger, height: 1.5)),
            ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      Text('$_total 个自定义标签', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      const Spacer(),
                      Text('按创建时间倒序 · 仅展示用户创建的自定义标签', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                  )
                else
                  AdminTable(
                    columns: const [
                      AdminCol('标签名称', flex: 368),
                      AdminCol('创建人', flex: 207),
                      AdminCol('使用人数', flex: 172),
                      AdminCol('创建时间', flex: 210),
                      AdminCol('操作', flex: 177, right: true),
                    ],
                    rows: rows,
                    empty: _empty(context),
                  ),
                AdminTableFoot(
                  left: const Text('删除后，App 端该标签不可再用'),
                  right: Text.rich(
                    TextSpan(
                      style: uiSans(size: 12, color: c.muted, height: 1.5),
                      children: [
                        const TextSpan(text: '共 '),
                        TextSpan(text: '$_total', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 个自定义标签'),
                      ],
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

Widget _empty(BuildContext context) {
  final c = context.c;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 38),
    child: Column(
      children: [
        Text('暂无自定义标签', style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
        Text('用户还没有创建需要管理的新标签。', style: uiSans(size: 13, color: c.muted, height: 1.7)),
      ],
    ),
  );
}
