import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class _Team {
  final String id, name, avatar, tone, meta, captain, visibility, people;
  String status;
  _Team(this.id, this.name, this.avatar, this.tone, this.meta, this.captain, this.visibility, this.people, this.status);
}

class AdminTeamsScreen extends StatefulWidget {
  const AdminTeamsScreen({super.key});
  @override
  State<AdminTeamsScreen> createState() => _AdminTeamsScreenState();
}

class _AdminTeamsScreenState extends State<AdminTeamsScreen> {
  final _search = TextEditingController();
  final List<_Team> _teams = [
    _Team('T-0012', '周末拍花小队', '花', 'sage', '周日 09:30 · 太子湾公园', '林野', '公开', '4 / 6', '招募中'),
    _Team('T-0008', '今晚西湖夜跑 · 5km', '跑', 'blue', '今天 19:00 · 西湖断桥', '陈野', '公开', '6 / 8', '招募中'),
    _Team('T-0005', '周六早市慢逛队', '市', 'sage', '周六 09:00 · 大马弄口', '周姨', '公开', '7 / 8', '已满员'),
    _Team('T-0021', '周日一起逛运河', '运', 'blue', '周日 15:00 · 拱宸桥', '阿哲', '私密', '5 / 6', '招募中'),
    _Team('T-0003', '晨间散步小队', '散', 'sage', '周六 07:30 · 河滨公园', '阿禾', '公开', '4 / 8', '已结束'),
    _Team('T-0017', '手机摄影：拍下你的周末', '摄', 'coral', '12-08 10:00 · 西湖文化广场', '周姨', '公开', '8 / 8', '已解散'),
    _Team('T-0009', '雨夜读书会', '读', 'teal', '周五 19:30 · 晓风书屋', '老程', '私密', '3 / 6', '已结束'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _search.text.trim().toLowerCase();
    final list = _teams.where((t) => q.isEmpty || t.name.toLowerCase().contains(q) || t.captain.toLowerCase().contains(q) || t.id.toLowerCase().contains(q)).toList();
    final rows = list.map((t) {
      final canDissolve = t.status == '招募中' || t.status == '已满员';
      final statusTone = t.status == '招募中' ? 'ok' : t.status == '已满员' ? 'blue' : 'neutral';
      return [
        Text(t.id, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(t.avatar, tone: t.tone),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text(t.meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        Text(t.captain, style: uiSans(size: 13, color: c.ink2, height: 1.55)),
        AdminTagChip(t.visibility, tone: t.visibility == '公开' ? 'sage' : 'neutral'),
        Text(t.people, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(t.status, tone: statusTone),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => showAdminToast(context, canDissolve ? '队伍详情会在完整版本里展开。' : '这是一支已${t.status == '已解散' ? '解散' : '结束'}的队伍，记录只读。')),
            if (canDissolve) ...[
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
          const AdminPageHead(
            eyebrow: 'TEAMS · 小局也需要被照看',
            title: '队伍管理',
            sub: '看看这些小局正在发生什么。确认后可以解散队伍，成员会收到通知。',
          ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      AdminSearchField(controller: _search, hint: '搜队伍名或队长', onChanged: (_) => setState(() {})),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            const TextSpan(text: '共 326 支队伍 · 最近活跃 '),
                            TextSpan(text: '${list.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 支'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
                  left: Text('共 326 支队伍 · 当前显示 ${list.length} 支'),
                  right: const Text('解散后，成员会在 App 内收到通知'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _dissolve(_Team t) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '队伍管理 / 解散',
      title: '解散${t.name}？',
      sub: '解散后，队伍会从 App 端关闭，${t.people.split(' ').first} 位成员会收到通知；这个操作不能撤销。',
      confirmLabel: '解散队伍',
    );
    if (ok && mounted) {
      setState(() => t.status = '已解散');
      showAdminToast(context, '已解散 ${t.name}。');
    }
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
