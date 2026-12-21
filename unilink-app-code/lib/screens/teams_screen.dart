import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class _Team {
  final String kind, big, title, state, sub, time, place, join, count;
  final bool ended, detail;
  final List<(String, String, String)> avatars;
  const _Team(this.kind, this.big, this.title, this.state, this.sub, this.time, this.place, this.join, this.avatars, this.count, {this.ended = false, this.detail = false});
}

class TeamsScreen extends StatelessWidget {
  const TeamsScreen({super.key});

  static const _teams = [
    _Team('run', '夜跑\n一起？', '今晚西湖夜跑 · 5km', '招募中', '陈野带队 · 从断桥出发，慢慢跑', '今天 19:00', '西湖断桥', '自由加入', [('野', 'sun', ''), ('禾', 'sage', ''), ('舟', 'coral', ''), ('+1', 'indigo', '')], '4 / 6 人 · 还差 2 人', detail: true),
    _Team('market', '早市\n慢慢逛', '周六早市慢逛队', '招募中', '周姨带队 · 不赶时间，新手也欢迎', '周六 09:00', '大马弄口', '答个小问题', [('周', 'coral', ''), ('蓝', 'indigo', ''), ('安', 'teal', ''), ('+3', 'rose', '')], '6 / 8 人 · 还差 2 人'),
    _Team('photo', '去拍\n周末', '手机摄影：拍下你的周末', '已结束', '阿哲带队 · 下次见啦，照片都收在队伍相册里。', '上周日', '运河广场', '', [('哲', 'indigo', ''), ('禾', 'sage', ''), ('野', 'sun', ''), ('+4', 'coral', '')], '7 人参与 · 已结束', ended: true),
  ];

  void _openMyTeams(BuildContext context) {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(title: '我的队伍', subtitle: '你在的队伍，都在这里慢慢攒着。', onClose: () => Navigator.of(context).pop()),
          UniListCard(
            children: [
              UniListRow(
                leading: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.coralSoft, borderRadius: BorderRadius.circular(13)),
                  child: AppIcon('users-outline', size: 21, color: c.coralInk),
                ),
                title: '周末拍花小队',
                subtitle: '我创建的 · 队长 · 还差 1 人',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed('/my-teams');
                },
              ),
              UniListRow(
                leading: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.sageSoft, borderRadius: BorderRadius.circular(13)),
                  child: AppIcon('users-outline', size: 21, color: c.sageInk),
                ),
                title: '晨间散步小队',
                subtitle: '我加入的 · 周六 07:30 · 河滨公园',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed('/my-teams');
                },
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
    return MainScaffold(
      active: 'teams',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(kicker: '小一点的局 · 更容易开口', title: '找个局，一起呀。'),
            _SearchRow(onTap: () => Navigator.of(context).pushNamed('/search')),
            const SizedBox(height: 12),
            _MyTeamsRow(onTap: () => _openMyTeams(context)),
            const SizedBox(height: 14),
            for (var i = 0; i < _teams.length; i++) ...[
              if (i > 0) const SizedBox(height: 24),
              _TeamCard(team: _teams[i]),
            ],
            const SizedBox(height: 18),
            Center(
              child: Text(
                '先到这里。没有合适的？去广场点右下角的「＋」，发起一个小局。',
                textAlign: TextAlign.center,
                style: uiSans(size: 12, color: c.muted, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  final VoidCallback onTap;
  const _SearchRow({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.lineStrong),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              AppIcon('search-outline', size: 20, color: c.muted),
              const SizedBox(width: 8),
              Expanded(child: Text('搜队伍、活动或想做的事', style: uiSans(size: 14, color: c.muted, height: 1.4))),
              Text('搜索', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyTeamsRow extends StatelessWidget {
  final VoidCallback onTap;
  const _MyTeamsRow({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(20),
            boxShadow: c.shadowSm,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 51,
                height: 34,
                child: Stack(
                  children: [
                    _TinyTeam('市', c.coral, left: 0),
                    _TinyTeam('跑', const Color(0xFF2348D8), left: 17, outline: c.surface),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('我的队伍', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                    Text('1 个在招募 · 1 个收藏着周末', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              AppIcon('chevron-right-outline', size: 20, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _TinyTeam(String label, Color color, {required double left, Color? outline}) {
    return Positioned(
      left: left,
      top: 0,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: outline == null ? null : [BoxShadow(color: outline, spreadRadius: 2)],
        ),
        child: Text(label, style: uiSerif(size: 14, weight: FontWeight.w700, color: const Color(0xFFFFF9ED), height: 1)),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  final _Team team;
  const _TeamCard({required this.team});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (team.detail) Navigator.of(context).pushNamed('/team-detail');
              else if (team.ended) showUniToast(context, '这支摄影小队已经结束，去看看其他正在招募的局吧。');
              else showUniToast(context, '周六早市慢逛队的详情会在完整版本里展开。');
            },
            child: _TeamCover(kind: team.kind, big: team.big),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (team.detail) Navigator.of(context).pushNamed('/team-detail');
                          else if (!team.ended) showUniToast(context, '周六早市慢逛队的详情会在完整版本里展开。');
                        },
                        child: Text(
                          team.title,
                          style: uiSerif(
                            size: 22,
                            weight: FontWeight.w800,
                            color: c.ink,
                            height: 1.35,
                            letterSpacing: -0.55,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      team.state,
                      style: uiSans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: team.ended ? c.muted : c.sageInk,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(team.sub, style: uiSans(size: 14, color: c.ink2, height: 1.65)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _MetaItem(icon: 'calendar-outline', text: team.time),
                    _MetaItem(icon: 'map-pin-outline', text: team.place),
                    if (team.join.isNotEmpty) _MetaItem(text: team.join),
                  ],
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.only(top: 13),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      _AvatarStack(team.avatars),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            TextSpan(text: team.count),
                          ],
                        ),
                      ),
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

class _MetaItem extends StatelessWidget {
  final String? icon;
  final String text;
  const _MetaItem({this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          AppIcon(icon!, size: 14, color: c.muted),
          const SizedBox(width: 4),
        ],
        Text(text, style: uiSans(size: 12, color: c.muted, height: 1.5)),
      ],
    );
  }
}

class _AvatarStack extends StatelessWidget {
  final List<(String, String, String)> avatars;
  const _AvatarStack(this.avatars);
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 28 + (avatars.length - 1) * 20,
      height: 28,
      child: Stack(
        children: [
          for (var i = 0; i < avatars.length; i++)
            Positioned(
              left: i * 20,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: c.surface, spreadRadius: 2)],
                ),
                child: Avatar(avatars[i].$1, tone: avatars[i].$2, size: 28),
              ),
            ),
        ],
      ),
    );
  }
}

class _TeamCover extends StatelessWidget {
  final String kind, big;
  const _TeamCover({required this.kind, required this.big});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    LinearGradient grad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
      stops: [0, 0.54, 1],
    );
    if (kind == 'market') {
      grad = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2F5D50), Color(0xFF4B7E69), Color(0xFFE2AA51)],
        stops: [0, 0.55, 1],
      );
    } else if (kind == 'photo') {
      grad = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF273C68), Color(0xFF5C5D84), Color(0xFFC18E78)],
        stops: [0, 0.5, 1],
      );
    }
    return SizedBox(
      height: 142,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
        child: Stack(
          children: [
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: grad))),
            if (kind == 'run') ...[
              Positioned(
                left: -20,
                bottom: -76,
                child: Transform.rotate(
                  angle: -11 * math.pi / 180,
                  child: Container(
                    width: 322,
                    height: 190,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.23), width: 20),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 26,
                top: 18,
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: c.sun,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.16), spreadRadius: 14)],
                  ),
                ),
              ),
            ] else if (kind == 'market') ...[
              Positioned(
                right: -24,
                top: -42,
                child: Container(
                  width: 142,
                  height: 142,
                  decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.86), shape: BoxShape.circle),
                ),
              ),
              Positioned(
                left: -40,
                bottom: -92,
                child: Transform.rotate(
                  angle: -8 * math.pi / 180,
                  child: Container(
                    width: 280,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.17), width: 20),
                    ),
                  ),
                ),
              ),
            ] else ...[
              Positioned(
                left: 22,
                bottom: -28,
                child: Container(
                  width: 160,
                  height: 110,
                  decoration: BoxDecoration(
                    color: const Color(0x3D0A1222),
                    borderRadius: const BorderRadius.vertical(top: Radius.elliptical(80, 55)),
                  ),
                ),
              ),
              Positioned(
                right: 28,
                top: 20,
                child: Transform.rotate(
                  angle: 8 * math.pi / 180,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: c.sun.withValues(alpha: 0.38),
                      border: Border.all(color: const Color(0xDBFFF9ED), width: 8),
                    ),
                  ),
                ),
              ),
            ],
            Positioned(
              left: 16,
              bottom: 12,
              child: Text(
                big,
                style: uiSerif(
                  size: 28,
                  weight: FontWeight.w800,
                  color: const Color(0xFFFFF9ED),
                  height: 1.08,
                  letterSpacing: -0.56,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
