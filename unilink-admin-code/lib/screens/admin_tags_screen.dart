import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class _Tag {
  final String id, name, creator, avatar, tone, useCount, created;
  final bool flagged;
  const _Tag(this.id, this.name, this.creator, this.avatar, this.tone, this.useCount, this.created, {this.flagged = false});
}

class AdminTagsScreen extends StatefulWidget {
  const AdminTagsScreen({super.key});
  @override
  State<AdminTagsScreen> createState() => _AdminTagsScreenState();
}

class _AdminTagsScreenState extends State<AdminTagsScreen> {
  final List<_Tag> _tags = [
    const _Tag('TAG-003', '#代购拼单', '远山', '山', 'blue', '3 人', '2026-12-17', flagged: true),
    const _Tag('TAG-001', '#周末去哪儿', '林野', '林', 'blue', '18 人', '2026-12-15'),
    const _Tag('TAG-002', '#早市搭子', '周姨', '周', 'coral', '9 人', '2026-12-11'),
    const _Tag('TAG-004', '#互赞互关', '周周', '周', 'teal', '5 人', '2026-12-09'),
  ];

  Future<void> _delete(_Tag t) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '标签管理 / 删除',
      title: '删除 ${t.name} ？',
      sub: '删除后，App 端会立即移除此标签；已经发布的内容不受影响，这个操作不能撤销。',
      confirmLabel: '删除标签',
    );
    if (ok && mounted) {
      setState(() => _tags.removeWhere((e) => e.id == t.id));
      showAdminToast(context, '已删除 ${t.name}。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = _tags.map((t) {
      return [
        Wrap(
          spacing: 5,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(t.name, style: uiSerif(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45, letterSpacing: -0.16)),
            if (t.flagged) const AdminTagChip('待留意', tone: 'coral'),
          ],
        ),
        Row(
          children: [
            AdminAvatar(t.avatar, tone: t.tone),
            const SizedBox(width: 9),
            Flexible(child: Text(t.creator, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55))),
          ],
        ),
        Text(t.useCount, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Text(t.created, style: uiSans(size: 12, color: c.muted, height: 1.55)),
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
          const AdminPageHead(
            eyebrow: 'TAGS · 会客厅里的小纸条',
            title: '标签管理',
            sub: '自定义标签像会客厅里的小纸条，不合适时可以轻轻拿走。删除后，App 端会立即生效。',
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
                        const TextSpan(text: ' 这里只处理用户创建的自定义标签；删除后不可恢复，已使用它的动态不受影响。'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      Text('${_tags.length} 个自定义标签', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      const Spacer(),
                      Text('按创建时间倒序 · 仅展示最近创建的自定义标签', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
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
                        TextSpan(text: '${_tags.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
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
