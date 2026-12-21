import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TeamDetailScreen extends StatefulWidget {
  const TeamDetailScreen({super.key});
  @override
  State<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends State<TeamDetailScreen> {
  bool _joined = false;
  bool _liked = false;
  bool _saved = false;
  int _members = 4;

  void _openJoin() {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '一起跑今晚这一段？',
            subtitle: '加入后，你会出现在成员里，也能进入队伍群聊。',
            onClose: () => Navigator.of(context).pop(),
          ),
          _SummaryBox(children: [
            _InfoLine(icon: 'calendar-outline', bg: c.primarySoft, fg: c.primarySoftInk, title: '今天 19:00 – 20:30'),
            _InfoLine(icon: 'map-pin-outline', bg: c.sunSoft, fg: c.sunSoftInk, title: '西湖断桥 · 北山街口'),
            _InfoLine(icon: 'users-outline', bg: c.sageSoft, fg: c.sageInk, title: '已有 $_members 人加入，上限 6 人'),
          ]),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('确认加入', onTap: () {
                  Navigator.of(context).pop();
                  setState(() {
                    _joined = true;
                    _members = 5;
                  });
                  showUniToast(context, '今晚 19:00 断桥见。');
                }),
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
    return UniScaffold(
      homeBar: false,
      bottom: _dock(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '队伍详情', onBack: () => Navigator.of(context).pushReplacementNamed('/teams')),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: c.line),
                boxShadow: c.shadowMd,
              ),
              child: Column(
                children: [
                  _cover(context),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '今晚西湖夜跑 · 5km',
                                style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.35, letterSpacing: -0.55),
                              ),
                            ),
                            IconAction(
                              _liked ? 'heart-filled' : 'heart-outline',
                              '${14 + (_liked ? 1 : 0)}',
                              active: _liked,
                              activeColor: c.coral,
                              onTap: () => setState(() => _liked = !_liked),
                            ),
                            IconAction(
                              _saved ? 'bookmark-filled' : 'bookmark-outline',
                              '${9 + (_saved ? 1 : 0)}',
                              active: _saved,
                              activeColor: c.primarySoftInk,
                              onTap: () => setState(() => _saved = !_saved),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('不拼配速，慢慢跑；新手友好，跑完在湖边吹吹风。', style: uiSans(size: 16, color: c.ink2, height: 1.65)),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.only(top: 14),
                          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                          child: Row(
                            children: [
                              const Avatar('野', tone: 'sun', size: 34),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text('陈野', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                                        const SizedBox(width: 6),
                                        const UniTag('队长', kind: UniTagKind.sun),
                                      ],
                                    ),
                                    const SizedBox(height: 1),
                                    Text('发起于昨天 · 通常晚上在线', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                                  ],
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => Navigator.of(context).pushNamed('/profile'),
                                child: SizedBox(
                                  height: 44,
                                  child: Row(
                                    children: [
                                      Text('看看队长', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                                      AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                                    ],
                                  ),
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
            ),
            const SizedBox(height: 18),
            _SummaryBox(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _InfoLine(icon: 'calendar-outline', bg: c.primarySoft, fg: c.primarySoftInk, title: '今天 19:00 – 20:30', sub: '预计 5 公里，跑完可以一起拉伸'),
                _InfoLine(icon: 'map-pin-outline', bg: c.sunSoft, fg: c.sunSoftInk, title: '西湖断桥 · 北山街口', sub: '断桥东侧石阶旁集合'),
                _InfoLine(icon: 'users-outline', bg: c.sageSoft, fg: c.sageInk, title: '6 人上限 · 自由加入', sub: '目前 $_members 位成员，还差一点就齐啦'),
              ],
            ),
            const SizedBox(height: 20),
            const SectionTitle('今晚一起做什么'),
            Text('从断桥出发，沿北山街跑到白堤再折返，全程约 5 公里。配速 7 分钟左右，陈野会压着最慢的配速，不会丢下任何人。', style: uiSans(size: 15, color: c.ink2, height: 1.8)),
            const SizedBox(height: 8),
            Text('第一次跑也没关系，记得穿一双舒服的鞋。跑完在湖边拉伸十分钟，再各自慢慢回家。', style: uiSans(size: 15, color: c.ink2, height: 1.8)),
            const SizedBox(height: 10),
            Transform.rotate(
              angle: -0.8 * math.pi / 180,
              child: PaperCard(
                tape: true,
                padding: const EdgeInsets.fromLTRB(16, 19, 16, 15),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('队长的小公告', style: uiSans(size: 12, weight: FontWeight.w700, color: c.coralInk, height: 1.5, letterSpacing: 0.72)),
                      const SizedBox(height: 5),
                      Text('今晚 19:00 断桥见。记得穿亮一点，方便认人；出发前吃点东西，别空腹跑。', style: uiSans(size: 14, weight: FontWeight.w500, color: c.ink, height: 1.7)),
                      const SizedBox(height: 7),
                      Text('陈野 · 1 小时前更新', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: SectionTitle('已经在一起的人')),
                Text.rich(
                  TextSpan(
                    style: uiSans(size: 13, color: c.muted, height: 1.5),
                    children: [
                      TextSpan(text: '$_members', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5)),
                      const TextSpan(text: ' / 6 人'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MemberPill(avatar: '野', tone: 'sun', name: '陈野', leader: true),
                const _MemberPill(avatar: '禾', tone: 'sage', name: '阿禾'),
                const _MemberPill(avatar: '舟', tone: 'coral', name: '小舟'),
                const _MemberPill(avatar: '蓝', tone: 'indigo', name: '阿蓝'),
                if (_joined) const _MemberPill(avatar: '我', tone: 'cobalt', name: '你', leader: true, label: '新加入'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 170,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
                    stops: [0, 0.54, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -20,
              bottom: -82,
              child: Transform.rotate(
                angle: -11 * math.pi / 180,
                child: Container(
                  width: 340,
                  height: 205,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.23), width: 22),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 20,
              right: 28,
              child: Container(
                width: 94,
                height: 94,
                decoration: BoxDecoration(
                  color: c.sun,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.17), spreadRadius: 15)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dock(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.only(top: 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _joined
                ? UniButton(
                    '进入群聊',
                    icon: 'message-outline',
                    block: true,
                    onTap: () => Navigator.of(context).pushNamed('/group-chat'),
                  )
                : UniButton(
                    '加入队伍',
                    block: true,
                    trailingIcon: 'arrow-right-outline',
                    onTap: _openJoin,
                  ),
          ),
          const SizedBox(height: 5),
          Text(
            _joined ? '已加入 · 今晚 19:00 断桥见' : '自由加入 · 加入后可以直接进群聊',
            textAlign: TextAlign.center,
            style: uiSans(size: 12, color: c.muted, height: 1.45),
          ),
          const HomeBar(),
        ],
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const _SummaryBox({required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6)});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String icon, title;
  final String? sub;
  final Color bg, fg;
  const _InfoLine({required this.icon, required this.bg, required this.fg, required this.title, this.sub});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: AppIcon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: uiSans(size: 14, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                if (sub != null) ...[
                  const SizedBox(height: 1),
                  Text(sub!, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberPill extends StatelessWidget {
  final String avatar, tone, name;
  final bool leader;
  final String? label;
  const _MemberPill({required this.avatar, required this.tone, required this.name, this.leader = false, this.label});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 5, 11, 5),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(avatar, tone: tone, size: 30),
          const SizedBox(width: 7),
          Text(name, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.4)),
          if (leader) ...[
            const SizedBox(width: 5),
            Text(label ?? '队长', style: uiSans(size: 12, weight: FontWeight.w600, color: label != null ? c.sageInk : c.primarySoftInk, height: 1.4)),
          ],
        ],
      ),
    );
  }
}
