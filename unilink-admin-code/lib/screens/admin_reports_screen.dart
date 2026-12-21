import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class _Report {
  String id, title, excerpt, typeLabel, typeMark, typeTone, reason, reporter, time, status, summary, extra;
  _Report(this.id, this.title, this.excerpt, this.typeLabel, this.typeMark, this.typeTone, this.reason, this.reporter, this.time, this.status, this.summary, this.extra);
}

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});
  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  int _filter = 0;

  final List<_Report> _reports = [
    _Report('R-1042', '陈野', '用户 U-0087 · 个人介绍', '用户', '用', 'blue', '广告引流', '林野', '12-17 20:41', 'pending', '个人介绍里写了「代购、拼单私聊」，疑似广告引流。', 'ID：U-0087 · 被举报内容：个人主页 · 注册于 2026-09-12'),
    _Report('R-1041', '今晚想沿西湖跑 5 公里…', '动态 P-2041 · 作者 陈野', '动态', '帖', 'coral', '人身攻击或骚扰', '阿禾', '12-17 19:26', 'pending', '评论中出现带有攻击性的措辞，上下文已保留。', 'ID：P-2041 · 作者：陈野 · 当前状态：展示中'),
    _Report('R-1040', '周末拍花小队', '队伍 T-0012 · 队长 林野', '队伍', '队', 'sage', '虚假信息', '小满', '12-17 17:02', 'pending', '活动地点写成太子湾公园，但实际集合点还在改。', 'ID：T-0012 · 队长：林野 · 当前 4 / 6 人'),
    _Report('R-1039', '远山', '用户 U-0102 · 个人介绍', '用户', '用', 'blue', '广告引流', '周姨', '12-16 22:15', 'processed', '', ''),
    _Report('R-1037', '今晚西湖夜跑 · 5km', '队伍 T-0008 · 队长 陈野', '队伍', '队', 'sage', '其他让我不舒服的情况', '匿名', '12-15 21:04', 'processed', '', ''),
    _Report('R-1038', '第一次来杭州，求推荐…', '动态 P-2038 · 作者 阿禾', '动态', '帖', 'coral', '诈骗或虚假信息', '阿哲', '12-16 18:30', 'rejected', '', ''),
  ];

  int _count(String s) => _reports.where((r) => r.status == s).length;
  String get _statusLabel => ['pending', 'processed', 'rejected'][_filter];

  Future<void> _openReport(_Report r) async {
    String? action;
    final confirmed = await showAdminDialog<bool>(
      context,
      width: 660,
      child: StatefulBuilder(builder: (ctx, setLocal) {
        final c = ctx.c;
        final options = [
          ('dismiss', '驳回举报', '保留原内容，结束这次处理'),
          ('delete', '删除内容', '内容从 App 端不可见'),
          ('ban', '封禁用户', '账号下线，不能继续互动'),
          ('dissolve', '解散队伍', '队伍关闭，成员会收到通知'),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '举报处理 · ${r.id} · ${r.typeLabel}',
              title: '这件事，怎么处理？',
              sub: '对象预览和举报信息都看清楚了，再决定下一步。',
              onClose: () => Navigator.of(ctx).pop(false),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 3, 22, 19),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(15), border: Border.all(color: c.line)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(13)),
                          child: Text(r.typeMark, style: uiSerif(size: 18, weight: FontWeight.w800, color: c.primarySoftInk, height: 1)),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.title, style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                              const SizedBox(height: 3),
                              Text(r.summary, style: uiSans(size: 13, color: c.ink2, height: 1.65)),
                              const SizedBox(height: 6),
                              Text(r.extra, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: c.lineStrong),
                    ),
                    child: Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        _context(ctx, '举报原因：', r.reason),
                        _context(ctx, '举报人：', r.reporter),
                        _context(ctx, '时间：', r.time),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('选择处理方式', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink2, height: 1.5)),
                  const SizedBox(height: 8),
                  Column(
                    children: [
                      for (var i = 0; i < options.length; i += 2)
                        Padding(
                          padding: EdgeInsets.only(bottom: i + 2 < options.length ? 8 : 0),
                          child: Row(
                            children: [
                              Expanded(child: _actionOption(ctx, options[i], action, (v) => setLocal(() => action = v))),
                              const SizedBox(width: 8),
                              Expanded(child: _actionOption(ctx, options[i + 1], action, (v) => setLocal(() => action = v))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AdminButton('先放一放', kind: AdminButtonKind.secondary, height: 40, onTap: () => Navigator.of(ctx).pop(false)),
                  const SizedBox(width: 9),
                  AdminButton('确认处理', icon: 'check-outline', height: 40, onTap: () {
                    if (action == null) {
                      showAdminToast(ctx, '先选择一种处理方式。');
                      return;
                    }
                    Navigator.of(ctx).pop(true);
                  }),
                ],
              ),
            ),
          ],
        );
      }),
    );
    if (confirmed != true || action == null || !mounted) return;
    setState(() => r.status = action == 'dismiss' ? 'rejected' : 'processed');
    showAdminToast(context, '${r.id} 已处理。');
  }

  Widget _context(BuildContext context, String label, String value) {
    final c = context.c;
    return Text.rich(
      TextSpan(
        style: uiSans(size: 12, color: c.muted, height: 1.6),
        children: [
          TextSpan(text: label),
          TextSpan(text: value, style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.6)),
        ],
      ),
    );
  }

  Widget _actionOption(BuildContext context, (String, String, String) opt, String? selected, ValueChanged<String> onChanged) {
    final c = context.c;
    final on = selected == opt.$1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(opt.$1),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        decoration: BoxDecoration(
          color: on ? c.primarySoft : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? c.primary : c.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.only(top: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? c.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: on ? c.primary : c.lineStrong, width: 1.5),
              ),
              child: on ? AdminIcon('check-outline', size: 11, color: c.primaryInk) : null,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(opt.$2, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                  const SizedBox(height: 2),
                  Text(opt.$3, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final filtered = _reports.where((r) => r.status == _statusLabel).toList();
    final rows = filtered.map((r) {
      final pending = r.status == 'pending';
      return [
        Text(r.id, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
            const SizedBox(height: 2),
            Text(r.excerpt, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        AdminTagChip(r.reason, tone: 'coral'),
        Text(r.reporter, style: uiSans(size: 13, color: c.ink2, height: 1.55)),
        Text(r.time, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(pending ? '待处理' : r.status == 'processed' ? '已处理' : '已驳回', tone: pending ? 'warn' : r.status == 'processed' ? 'ok' : 'neutral'),
        Align(
          alignment: Alignment.centerRight,
          child: AdminButton(
            pending ? '处理' : '查看',
            kind: pending ? AdminButtonKind.soft : AdminButtonKind.ghost,
            small: true,
            onTap: pending ? () => _openReport(r) : () => showAdminToast(context, '这是一条${r.status == 'processed' ? '已处理' : '已驳回'}的举报，处理记录只读。'),
          ),
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/reports',
      crumb: '举报管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHead(
            eyebrow: 'MODERATION · 看清楚，再决定',
            title: '举报管理',
            sub: '先把事实看清楚，再决定怎么处理。今天还有 ${_count('pending')} 条举报待看。',
            actions: AdminButton('刷新列表', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: () => showAdminToast(context, '举报列表已是最新。')),
          ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      AdminFilterTabs(
                        tabs: [('待处理', _count('pending')), ('已处理', _count('processed')), ('已驳回', _count('rejected'))],
                        selected: _filter,
                        onChanged: (v) => setState(() => _filter = v),
                      ),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            const TextSpan(text: '当前分类：'),
                            TextSpan(text: ['待处理', '已处理', '已驳回'][_filter]),
                            const TextSpan(text: ' · '),
                            TextSpan(text: '${filtered.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 条'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                AdminTable(
                  columns: const [
                    AdminCol('举报编号', flex: 132),
                    AdminCol('对象 / 摘要', flex: 269),
                    AdminCol('原因', flex: 201),
                    AdminCol('举报人', flex: 103),
                    AdminCol('时间', flex: 160),
                    AdminCol('状态', flex: 143),
                    AdminCol('操作', flex: 126, right: true),
                  ],
                  rows: rows,
                ),
                AdminTableFoot(
                  left: const Text('处理结果会同步到 App 端'),
                  right: Text.rich(
                    TextSpan(
                      style: uiSans(size: 12, color: c.muted, height: 1.5),
                      children: [
                        const TextSpan(text: '待处理 '),
                        TextSpan(text: '${_count('pending')}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 条 · 已处理 '),
                        TextSpan(text: '${_count('processed')}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 条 · 已驳回 '),
                        TextSpan(text: '${_count('rejected')}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 条'),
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
