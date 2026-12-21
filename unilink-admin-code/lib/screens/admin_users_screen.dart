import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class _User {
  final String id, name, avatar, tone, sub, phone, registered;
  String state;
  _User(this.id, this.name, this.avatar, this.tone, this.sub, this.phone, this.registered, this.state);
}

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _search = TextEditingController();
  final List<_User> _users = [
    _User('U-0102', '远山', '山', 'blue', 'yuanshan · 男 · 32', '139****0663', '2026-11-28', 'banned'),
    _User('U-0087', '陈野', '野', 'sun', 'chenye · 男 · 24', '138****2401', '2026-09-12', 'active'),
    _User('U-0041', '周姨', '周', 'coral', 'zhouyi · 女 · 58', '137****1180', '2026-10-02', 'active'),
    _User('U-0106', '阿禾', '禾', 'sage', 'ahe · 女 · 25', '186****0314', '2026-11-03', 'active'),
    _User('U-0075', '阿哲', '哲', 'blue', 'azhe · 男 · 27', '135****8820', '2026-08-21', 'active'),
    _User('U-0088', '小满', '满', 'sage', 'xiaoman · 女 · 19', '150****0908', '2026-09-01', 'active'),
    _User('U-0032', '老程', '程', 'teal', 'laocheng · 男 · 60', '133****5527', '2026-07-19', 'active'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _ban(_User u) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '用户管理 / 封禁',
      title: '封禁 ${u.name}？',
      sub: '封禁后，该用户会立即下线，TA 带队的队伍将被解散，无法继续互动。',
      confirmLabel: '确认封禁',
    );
    if (ok && mounted) {
      setState(() => u.state = 'banned');
      showAdminToast(context, '已封禁 ${u.name}，账号已下线。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _search.text.trim().toLowerCase();
    final list = _users.where((u) => q.isEmpty || u.name.toLowerCase().contains(q) || u.sub.toLowerCase().contains(q) || u.id.toLowerCase().contains(q) || u.phone.contains(q)).toList();
    final rows = list.map((u) {
      final banned = u.state == 'banned';
      return [
        Text(u.id, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(u.avatar, tone: u.tone),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text(u.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        Text(u.phone, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(banned ? '已封禁' : '正常', tone: banned ? 'bad' : 'ok'),
        Text(u.registered, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => showAdminToast(context, '用户详情页会在完整版本里展开。')),
            const SizedBox(width: 6),
            if (banned)
              AdminButton('解封', kind: AdminButtonKind.soft, small: true, onTap: () {
                setState(() => u.state = 'active');
                showAdminToast(context, '已解除 ${u.name} 的封禁。');
              })
            else
              AdminButton('封禁', kind: AdminButtonKind.dangerSoft, small: true, onTap: () => _ban(u)),
          ],
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/users',
      crumb: '用户管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHead(
            eyebrow: 'PEOPLE · 让每一次相遇都安心',
            title: '用户管理',
            sub: '找到一个人，再决定要不要请他暂时离开会客厅。封禁与解封都会即时生效。',
          ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      AdminSearchField(controller: _search, hint: '搜用户名、昵称或手机号', onChanged: (_) => setState(() {})),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            const TextSpan(text: '共 2,486 位用户 · 列表展示最近活跃的 '),
                            TextSpan(text: '${list.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 位'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                AdminTable(
                  columns: const [
                    AdminCol('用户编号', flex: 139),
                    AdminCol('用户', flex: 302),
                    AdminCol('手机号', flex: 168),
                    AdminCol('状态', flex: 150),
                    AdminCol('注册时间', flex: 157),
                    AdminCol('操作', flex: 218, right: true),
                  ],
                  rows: rows,
                  empty: _empty(context, '没有找到这位用户', '换个昵称、用户名或手机号试试。'),
                ),
                AdminTableFoot(
                  left: Text('共 2,486 位用户 · 当前显示 ${list.length} 位'),
                  right: const Text('封禁后，账号会立即下线'),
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
