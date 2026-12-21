import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminOverviewScreen extends StatelessWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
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
            actions: AdminButton('去处理举报', icon: 'flag-outline', onTap: () => Navigator.of(context).pushNamed('/reports')),
          ),
          Row(
            children: [
              Expanded(child: _statCard(context, '注册用户', 'users-outline', '2,486', '+32', '本周新增')),
              const SizedBox(width: 15),
              Expanded(child: _statCard(context, '动态总数', 'photo-outline', '8,912', '+146', '本周新增', variant: 'primary')),
              const SizedBox(width: 15),
              Expanded(child: _statCard(context, '队伍总数', 'compass-outline', '326', '+9', '本周新增')),
              const SizedBox(width: 15),
              Expanded(child: _statCard(context, '待处理举报', 'flag-outline', '3', '1 条用户举报', '今天新增 2 条', variant: 'alert')),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 145, child: _pendingPanel(context)),
              const SizedBox(width: 17),
              Expanded(
                flex: 55,
                child: Column(
                  children: [
                    _noteCard(context),
                    const SizedBox(height: 17),
                    _pulsePanel(context),
                  ],
                ),
              ),
            ],
          ),
        ],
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

  Widget _pendingPanel(BuildContext context) {
    final c = context.c;
    final items = [
      ('用', 'primary', '陈野', '用户', 'sun', '广告引流', 'coral', '疑似在个人介绍里留下引流联系方式 · 举报人 林野', '20:41'),
      ('帖', 'coral', '今晚想沿西湖跑 5 公里…', null, null, '人身攻击或骚扰', 'coral', '评论中出现带有攻击性的措辞 · 举报人 阿禾', '19:26'),
      ('队', 'sage', '周末拍花小队', '队伍', 'sun', '虚假信息', 'coral', '活动地点与实际情况不符 · 举报人 小满', '17:02'),
    ];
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
                      Text('最近这 3 条，先看看事实，再做决定。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).pushNamed('/reports'),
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
          for (final i in items) ...[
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
                      color: i.$2 == 'primary' ? c.primarySoft : i.$2 == 'coral' ? c.coralSoft : c.sageSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      i.$1,
                      style: uiSerif(
                        size: 18,
                        weight: FontWeight.w800,
                        color: i.$2 == 'primary' ? c.primarySoftInk : i.$2 == 'coral' ? const Color(0xFF6A2B1C) : c.sageInk,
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
                              child: Text(i.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                            ),
                            if (i.$4 != null) ...[const SizedBox(width: 8), AdminTagChip(i.$4!, tone: i.$5!)],
                            const SizedBox(width: 8),
                            AdminTagChip(i.$6, tone: i.$7),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(i.$8, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(i.$9, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  const SizedBox(width: 10),
                  AdminButton('去看', kind: AdminButtonKind.soft, small: true, onTap: () => Navigator.of(context).pushNamed('/reports')),
                ],
              ),
            ),
          ],
          AdminTableFoot(
            left: const Text('处理结果会同步到 App 端'),
            right: Text.rich(
              TextSpan(
                style: uiSans(size: 12, color: c.muted, height: 1.5),
                children: [
                  const TextSpan(text: '待处理 '),
                  TextSpan(text: '3', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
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
                Text('值班便签 · 12 月 17 日', style: uiSans(size: 12, weight: FontWeight.w600, color: c.sunSoftInk, height: 1.5)),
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

  Widget _pulsePanel(BuildContext context) {
    final c = context.c;
    final rows = [
      ('今日新增举报', '7'),
      ('今天已处理', '4'),
      ('平均处理用时', '18 分钟'),
      ('本周友善提醒', '12 次'),
    ];
    return AdminPanel(
      // 设计稿 .day-pulse 自带 padding:17px 18px 16px；内部 panel-head 还有 17px 18px 3px，
      // 行容器再内缩 18px。这里把外层 padding 补齐，标题和行线才不会贴边。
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
                Text('截至 20:50 的治理摘要', style: uiSans(size: 12, color: c.muted, height: 1.55)),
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
