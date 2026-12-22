import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({super.key});
  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  AdminOverview? _overview;
  List<AdminReportItem> _pending = const [];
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
        adminStore.refreshOverview(),
        adminStore.api.listReports(status: 'PENDING', page: 1, pageSize: 5),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = results[0] as AdminOverview;
        _pending = (results[1] as AdminPageResult<AdminReportItem>).list;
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
        _error = '加载概览失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ov = _overview ?? adminStore.overview;
    final pendingCount = ov?.pendingReportCount ?? 0;

    return AdminShell(
      active: '/',
      crumb: '概览',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHead(
            eyebrow: 'OVERVIEW · 今天的日光会客厅',
            title: '今天，先照看什么？',
            sub: '从最需要被回应的那一条开始。其余的事，慢慢来。',
            actions: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminButton('刷新', icon: 'refresh-outline', kind: AdminButtonKind.secondary, onTap: _load),
                const SizedBox(width: 9),
                AdminButton('去处理举报', icon: 'flag-outline', onTap: () => Navigator.of(context).pushReplacementNamed('/reports')),
              ],
            ),
          ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: c.dangerSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.danger.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(_error!, style: uiSans(size: 13, color: c.danger, height: 1.5))),
                  AdminButton('重试', kind: AdminButtonKind.dangerSoft, small: true, onTap: _load),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(child: _statCard(context, '注册用户', 'users-outline', ov == null ? '—' : '${ov.userCount}', '普通用户', '不含管理员')),
              const SizedBox(width: 15),
              Expanded(child: _statCard(context, '动态总数', 'photo-outline', ov == null ? '—' : '${ov.postCount}', '展示中', '未下架内容', variant: 'primary')),
              const SizedBox(width: 15),
              Expanded(child: _statCard(context, '活跃队伍', 'compass-outline', ov == null ? '—' : '${ov.teamCount}', '未解散', '含招募中与已结束')),
              const SizedBox(width: 15),
              _statCardWrapper(context, ov, pendingCount),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 145, child: _pendingPanel(context, pendingCount)),
              const SizedBox(width: 17),
              Expanded(
                flex: 55,
                child: Column(
                  children: [
                    _noteCard(context),
                    const SizedBox(height: 17),
                    _pulsePanel(context, ov),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCardWrapper(BuildContext context, AdminOverview? ov, int pendingCount) {
    return Expanded(
      child: _statCard(
        context,
        '待处理举报',
        'flag-outline',
        ov == null ? '—' : '$pendingCount',
        pendingCount > 0 ? '待核验' : '已清空',
        pendingCount > 0 ? '请优先处理' : '会客厅很安静',
        variant: 'alert',
      ),
    );
  }

  Widget _statCard(BuildContext context, String label, String icon, String value, String delta, String foot, {String variant = ''}) {
    final c = context.c;
    final primary = variant == 'primary';
    final alert = variant == 'alert';
    final bg = primary ? c.primary : alert ? c.sunSoft : c.surface;
    final fg = primary ? c.primaryInk : c.ink;
    final footColor = primary ? const Color(0xC7FFFAF0) : alert ? c.sunSoftInk : c.muted;
    final deltaColor = primary ? c.sun : alert ? c.sunSoftInk : c.primarySoftInk;
    final iconBg = primary ? Colors.white.withValues(alpha: 0.17) : alert ? Colors.white.withValues(alpha: 0.46) : c.surface2;
    final iconFg = primary ? c.primaryInk : alert ? c.sunInk : c.ink2;
    return Container(
      clipBehavior: Clip.hardEdge,
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 15),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: alert ? const Color(0xFFF0D693) : primary ? Colors.transparent : c.line),
        boxShadow: c.shadowSm,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            bottom: -42,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: primary ? c.sun.withValues(alpha: 0.22) : alert ? c.sunSoft : c.sunSoft.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(label, style: uiSans(size: 12, weight: FontWeight.w600, color: fg.withValues(alpha: 0.82), height: 1.5, letterSpacing: 0.12))),
                  Container(
                    width: 31,
                    height: 31,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
                    child: AdminIcon(icon, size: 17, color: iconFg),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(value, style: uiSerif(size: 34, weight: FontWeight.w900, color: fg, height: 1.22, letterSpacing: -1.19)),
              const SizedBox(height: 9),
              Row(
                children: [
                  Text(delta, style: uiSans(size: 12, weight: FontWeight.w700, color: deltaColor, height: 1.5)),
                  const SizedBox(width: 5),
                  Flexible(child: Text(foot, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: footColor, height: 1.5))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pendingPanel(BuildContext context, int pendingCount) {
    final c = context.c;
    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('待处理的举报', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.5, letterSpacing: -0.16)),
                      const SizedBox(height: 4),
                      Text(
                        _loading
                            ? '正在同步最新举报列表…'
                            : pendingCount == 0
                                ? '暂时没有待处理举报，会客厅一切安好。'
                                : '最近这 ${_pending.length} 条，先看看事实，再做决定。',
                        style: uiSans(size: 12, color: c.muted, height: 1.55),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).pushReplacementNamed('/reports'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                      child: Row(
                        children: [
                          Text('查看全部', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
                          const SizedBox(width: 3),
                          AdminIcon('chevron-right-outline', size: 14, color: c.primarySoftInk),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 42),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
            )
          else if (_pending.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 42),
              child: Column(
                children: [
                  Text('暂时没有待处理举报', style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
                  Text('当有用户发起举报时，会第一时间出现在这里。', style: uiSans(size: 13, color: c.muted, height: 1.7)),
                ],
              ),
            )
          else
            for (final r in _pending)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: r.typeTone == 'primary'
                            ? c.primarySoft
                            : r.typeTone == 'coral'
                                ? c.coralSoft
                                : r.typeTone == 'blue'
                                    ? c.primarySoft
                                    : c.sageSoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        r.typeMark,
                        style: uiSerif(
                          size: 18,
                          weight: FontWeight.w800,
                          color: r.typeTone == 'coral'
                              ? const Color(0xFF6A2B1C)
                              : r.typeTone == 'sage'
                                  ? c.sageInk
                                  : c.primarySoftInk,
                          height: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.targetSummary.isEmpty ? '${r.typeLabel} #${r.targetId}' : r.targetSummary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.5),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AdminTagChip(r.typeLabel, tone: 'sun'),
                              const SizedBox(width: 8),
                              AdminTagChip(r.reasonLabel, tone: 'coral'),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${(r.description != null && r.description!.isNotEmpty) ? r.description! : '无补充说明'} · 举报人 ${r.reporter?.nickname ?? '未知'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uiSans(size: 12, color: c.muted, height: 1.55),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(formatAdminShortTime(r.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    const SizedBox(width: 10),
                    AdminButton('去看', kind: AdminButtonKind.soft, small: true, onTap: () => Navigator.of(context).pushReplacementNamed('/reports')),
                  ],
                ),
              ),
          AdminTableFoot(
            left: const Text('处理结果会同步到 App 端'),
            right: Text.rich(
              TextSpan(
                style: uiSans(size: 12, color: c.muted, height: 1.5),
                children: [
                  const TextSpan(text: '待处理 '),
                  TextSpan(text: '$pendingCount', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                  const TextSpan(text: ' 条'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noteCard(BuildContext context) {
    final c = context.c;
    final now = DateTime.now();
    return Transform.rotate(
      angle: 1.4 * math.pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(18, 21, 18, 17),
            decoration: BoxDecoration(
              color: c.sunSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEEDB9E)),
              boxShadow: c.shadowSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A NOTE FOR TODAY', style: uiSans(size: 12, weight: FontWeight.w800, color: c.sunSoftInk, height: 1.5, letterSpacing: 1.44)),
                const SizedBox(height: 8),
                Text('先处理，\n再慢慢看。', style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.4, letterSpacing: -0.55)),
                const SizedBox(height: 9),
                Text('新人的第一次活动，最容易让人犹豫。遇到举报时，先把事实看清楚，再做决定。', style: uiSans(size: 12, color: c.ink2, height: 1.75)),
                const SizedBox(height: 12),
                Text('值班便签 · ${now.month} 月 ${now.day} 日', style: uiSans(size: 12, weight: FontWeight.w600, color: c.sunSoftInk, height: 1.5)),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Transform.rotate(
              angle: -2 * math.pi / 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++) Container(width: 9.5, height: 18, color: i.isEven ? const Color(0x8CD9AE5D) : const Color(0xA6FAE4AA)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pulsePanel(BuildContext context, AdminOverview? ov) {
    final c = context.c;
    final rows = [
      ('普通用户总数', ov == null ? '—' : '${ov.userCount}'),
      ('展示中动态', ov == null ? '—' : '${ov.postCount}'),
      ('活跃队伍数', ov == null ? '—' : '${ov.teamCount}'),
      ('待处理举报', ov == null ? '—' : '${ov.pendingReportCount}'),
    ];
    return AdminPanel(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('今天的节奏', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.5, letterSpacing: -0.16)),
                const SizedBox(height: 4),
                Text('实时后端治理摘要', style: uiSans(size: 12, color: c.muted, height: 1.55)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 15),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++)
                  Container(
                    padding: EdgeInsets.only(top: 9, bottom: i == rows.length - 1 ? 0 : 9),
                    decoration: i == rows.length - 1 ? null : BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(child: Text(rows[i].$1, style: uiSans(size: 12, color: c.muted, height: 1.5))),
                        Text(rows[i].$2, style: uiSerif(size: 18, weight: FontWeight.w800, color: c.ink, height: 1.3, letterSpacing: -0.36)),
                      ],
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
