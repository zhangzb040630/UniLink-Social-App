import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});
  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  static const _statuses = ['PENDING', 'HANDLED', 'DISMISSED'];
  static const _labels = ['待处理', '已处理', '已驳回'];

  int _filter = 0;
  List<AdminReportItem> _reports = const [];
  List<int> _counts = [0, 0, 0];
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
        adminStore.api.listReports(status: _statuses[_filter], page: 1, pageSize: 50),
        adminStore.api.listReports(status: 'PENDING', page: 1, pageSize: 1),
        adminStore.api.listReports(status: 'HANDLED', page: 1, pageSize: 1),
        adminStore.api.listReports(status: 'DISMISSED', page: 1, pageSize: 1),
      ]);
      if (!mounted) return;
      setState(() {
        _reports = results[0].list;
        _counts = [results[1].total, results[2].total, results[3].total];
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
        _error = '加载举报列表失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  List<(String, String, String)> _optionsForTarget(String targetType) {
    return switch (targetType) {
      'USER' => const [
          ('DISMISS', '驳回举报', '保留账号正常状态，结束这次处理'),
          ('BAN_USER', '封禁用户', '账号立即下线并解散其所带队伍'),
        ],
      'POST' || 'COMMENT' => const [
          ('DISMISS', '驳回举报', '保留原内容，结束这次处理'),
          ('DELETE_CONTENT', '删除内容', '内容从 App 端立即不可见'),
          ('BAN_USER', '封禁作者', '封禁发布者并立即踢下线'),
        ],
      'TEAM' => const [
          ('DISMISS', '驳回举报', '保留队伍正常状态，结束这次处理'),
          ('DISSOLVE_TEAM', '解散队伍', '队伍关闭，成员会收到通知'),
          ('BAN_USER', '封禁队长', '封禁队长并联动解散其队伍'),
        ],
      _ => const [
          ('DISMISS', '驳回举报', '保留原内容，结束这次处理'),
        ],
    };
  }

  Future<void> _openReport(AdminReportItem r) async {
    String? action;
    final options = _optionsForTarget(r.targetType);
    final confirmed = await showAdminDialog<bool>(
      context,
      width: 660,
      child: StatefulBuilder(builder: (ctx, setLocal) {
        final c = ctx.c;
        final authorText = r.targetAuthor == null
            ? '—'
            : '${r.targetAuthor!.nickname}（@${r.targetAuthor!.username}）';
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '举报处理 · ${r.displayId} · ${r.typeLabel}',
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
                              Text(
                                r.targetSummary.isEmpty ? '${r.typeLabel} #${r.targetId}' : r.targetSummary,
                                style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                (r.description != null && r.description!.isNotEmpty) ? r.description! : '举报人未填写补充说明。',
                                style: uiSans(size: 13, color: c.ink2, height: 1.65),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '目标 ID：${r.targetId} · 对象作者/队长：$authorText · 当前状态：${r.targetClosed ? '已处理/已下线' : '正常展示'}',
                                style: uiSans(size: 12, color: c.muted, height: 1.5),
                              ),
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
                        _context(ctx, '举报原因：', r.reasonLabel),
                        _context(ctx, '举报人：', r.reporter?.nickname ?? '未知'),
                        _context(ctx, '时间：', formatAdminTime(r.createdAt)),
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
                              if (i + 1 < options.length)
                                Expanded(child: _actionOption(ctx, options[i + 1], action, (v) => setLocal(() => action = v)))
                              else
                                const Expanded(child: SizedBox.shrink()),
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
    try {
      await adminStore.api.handleReport(r.id, action!);
      if (!mounted) return;
      showAdminToast(context, '${r.displayId} 已处理。');
      await Future.wait([_load(), adminStore.refreshOverview()]);
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    } catch (_) {
      if (mounted) showAdminToast(context, '处理举报失败，请稍后重试。');
    }
  }

  void _showHandledDetail(AdminReportItem r) {
    showAdminDialog<void>(
      context,
      width: 520,
      child: Builder(builder: (ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '处理记录 · ${r.displayId}',
              title: '${r.typeLabel} · ${r.statusLabel}',
              sub: '这是一条已归档的举报处理记录（只读）。',
              onClose: () => Navigator.of(ctx).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _kv(ctx, '对象摘要', r.targetSummary.isEmpty ? '${r.typeLabel} #${r.targetId}' : r.targetSummary),
                  _kv(ctx, '举报原因', r.reasonLabel),
                  _kv(ctx, '补充说明', (r.description != null && r.description!.isNotEmpty) ? r.description! : '无'),
                  _kv(ctx, '举报人', r.reporter?.nickname ?? '未知'),
                  _kv(ctx, '处理动作', r.actionLabel),
                  _kv(ctx, '处理时间', formatAdminTime(r.handledAt)),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AdminButton('关闭', kind: AdminButtonKind.secondary, height: 38, onTap: () => Navigator.of(ctx).pop()),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _kv(BuildContext context, String label, String value) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 82, child: Text(label, style: uiSans(size: 12, color: c.muted, height: 1.6))),
          Expanded(child: Text(value, style: uiSans(size: 13, color: c.ink, height: 1.6))),
        ],
      ),
    );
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
    final rows = _reports.map((r) {
      final pending = r.status == 'PENDING';
      final tone = pending ? 'warn' : r.status == 'HANDLED' ? 'ok' : 'neutral';
      return [
        Text(r.displayId, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.targetSummary.isEmpty ? '${r.typeLabel} #${r.targetId}' : r.targetSummary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55),
            ),
            const SizedBox(height: 2),
            Text(
              '${r.typeLabel} #${r.targetId}${r.targetAuthor != null ? ' · ${r.targetAuthor!.nickname}' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uiSans(size: 12, color: c.muted, height: 1.5),
            ),
          ],
        ),
        AdminTagChip(r.reasonLabel, tone: 'coral'),
        Text(r.reporter?.nickname ?? '未知', style: uiSans(size: 13, color: c.ink2, height: 1.55)),
        Text(formatAdminShortTime(r.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(r.statusLabel, tone: tone),
        Align(
          alignment: Alignment.centerRight,
          child: AdminButton(
            pending ? '处理' : '查看',
            kind: pending ? AdminButtonKind.soft : AdminButtonKind.ghost,
            small: true,
            onTap: pending ? () => _openReport(r) : () => _showHandledDetail(r),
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
            sub: '先把事实看清楚，再决定怎么处理。当前还有 ${_counts[0]} 条举报待看。',
            actions: AdminButton('刷新列表', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: _load),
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
                      AdminFilterTabs(
                        tabs: [('待处理', _counts[0]), ('已处理', _counts[1]), ('已驳回', _counts[2])],
                        selected: _filter,
                        onChanged: (v) {
                          setState(() => _filter = v);
                          _load();
                        },
                      ),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            const TextSpan(text: '当前分类：'),
                            TextSpan(text: _labels[_filter]),
                            const TextSpan(text: ' · '),
                            TextSpan(text: '${_reports.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 条'),
                          ],
                        ),
                      ),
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
                      AdminCol('举报编号', flex: 132),
                      AdminCol('对象 / 摘要', flex: 269),
                      AdminCol('原因', flex: 201),
                      AdminCol('举报人', flex: 103),
                      AdminCol('时间', flex: 160),
                      AdminCol('状态', flex: 143),
                      AdminCol('操作', flex: 126, right: true),
                    ],
                    rows: rows,
                    empty: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 38),
                      child: Column(
                        children: [
                          Text('暂无${_labels[_filter]}举报', style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
                          Text('当前筛选分类下没有记录。', style: uiSans(size: 13, color: c.muted, height: 1.7)),
                        ],
                      ),
                    ),
                  ),
                AdminTableFoot(
                  left: const Text('处理结果会同步到 App 端'),
                  right: Text.rich(
                    TextSpan(
                      style: uiSans(size: 12, color: c.muted, height: 1.5),
                      children: [
                        const TextSpan(text: '待处理 '),
                        TextSpan(text: '${_counts[0]}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 条 · 已处理 '),
                        TextSpan(text: '${_counts[1]}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                        const TextSpan(text: ' 条 · 已驳回 '),
                        TextSpan(text: '${_counts[2]}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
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
