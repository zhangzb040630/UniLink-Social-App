import 'dart:async';
import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminTeamsScreen extends StatefulWidget {
  const AdminTeamsScreen({super.key});
  @override
  State<AdminTeamsScreen> createState() => _AdminTeamsScreenState();
}

class _AdminTeamsScreenState extends State<AdminTeamsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<AdminTeamItem> _teams = const [];
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await adminStore.api.listTeams(keyword: _search.text, page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _teams = page.list;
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
        _error = '加载队伍列表失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  Future<void> _dissolve(AdminTeamItem t) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '队伍管理 / 解散',
      title: '解散「${t.title}」？',
      sub: '解散后，队伍会从 App 端关闭，${t.memberCount} 位成员会收到通知；这个操作不能撤销。',
      confirmLabel: '解散队伍',
    );
    if (!ok || !mounted) return;
    try {
      await adminStore.api.dissolveTeam(t.id);
      if (!mounted) return;
      showAdminToast(context, '已解散 ${t.title}。');
      await Future.wait([_load(), adminStore.refreshOverview()]);
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    }
  }

  void _showDetail(AdminTeamItem t) {
    showAdminDialog<void>(
      context,
      width: 520,
      child: Builder(builder: (ctx) {
        final c = ctx.c;
        Widget row(String k, String v) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 82, child: Text(k, style: uiSans(size: 12, color: c.muted, height: 1.6))),
                  Expanded(child: Text(v, style: uiSans(size: 13, color: c.ink, height: 1.6))),
                ],
              ),
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '队伍详情 · ${t.displayId} · ${t.statusLabel}',
              title: t.title,
              sub: '队长：${t.leaderDisplay} · ${t.visibilityLabel} · ${t.joinTypeLabel}',
              onClose: () => Navigator.of(ctx).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  row('简介', (t.description != null && t.description!.isNotEmpty) ? t.description! : '暂无简介'),
                  row('地点', (t.location != null && t.location!.isNotEmpty) ? t.location! : '未填写'),
                  row('活动时间', formatAdminTime(t.eventTime)),
                  row('人数', t.peopleLabel),
                  row('创建时间', formatAdminTime(t.createdAt)),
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

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = _teams.map((t) {
      final metaParts = <String>[];
      if (t.eventTime != null) metaParts.add(formatAdminShortTime(t.eventTime));
      if (t.location != null && t.location!.isNotEmpty) metaParts.add(t.location!);
      final meta = metaParts.isEmpty ? t.joinTypeLabel : metaParts.join(' · ');
      return [
        Text(t.displayId, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(avatarChar(t.title), tone: avatarToneForId(t.id)),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        Text(t.leaderDisplay, style: uiSans(size: 13, color: c.ink2, height: 1.55)),
        AdminTagChip(t.visibilityLabel, tone: t.visibility == 'PUBLIC' ? 'sage' : 'neutral'),
        Text(t.peopleLabel, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(t.statusLabel, tone: t.statusTone),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => _showDetail(t)),
            if (t.canDissolve) ...[
              const SizedBox(width: 6),
              AdminButton('解散', kind: AdminButtonKind.dangerSoft, small: true, onTap: () => _dissolve(t)),
            ],
          ],
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/teams',
      crumb: '队伍管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHead(
            eyebrow: 'TEAMS · 小局也需要被照看',
            title: '队伍管理',
            sub: '看看这些小局正在发生什么。确认后可以解散队伍，成员会收到通知。',
            actions: AdminButton('刷新', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: _load),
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
                      AdminSearchField(controller: _search, hint: '搜队伍名或队长', onChanged: _onSearchChanged),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            TextSpan(text: '共 $_total 支队伍 · 当前显示 '),
                            TextSpan(text: '${_teams.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 支'),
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
                      AdminCol('队伍编号', flex: 134),
                      AdminCol('队伍', flex: 352),
                      AdminCol('队长', flex: 86),
                      AdminCol('可见性', flex: 108),
                      AdminCol('人数', flex: 98),
                      AdminCol('状态', flex: 145),
                      AdminCol('操作', flex: 211, right: true),
                    ],
                    rows: rows,
                    empty: _empty(context, '没有找到相关队伍', '换个队伍名或队长试试。'),
                  ),
                AdminTableFoot(
                  left: Text('共 $_total 支队伍 · 当前显示 ${_teams.length} 支'),
                  right: const Text('解散后，成员会在 App 内收到通知'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _empty(BuildContext context, String title, String sub) {
  final c = context.c;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 38),
    child: Column(
      children: [
        Text(title, style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
        Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.7)),
      ],
    ),
  );
}
