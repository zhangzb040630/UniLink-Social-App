import 'dart:async';
import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<AdminUserItem> _users = const [];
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
      final page = await adminStore.api.listUsers(keyword: _search.text, page: 1, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _users = page.list;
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
        _error = '加载用户列表失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  Future<void> _ban(AdminUserItem u) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '用户管理 / 封禁',
      title: '封禁 ${u.nickname}？',
      sub: '封禁后，该用户会立即下线，TA 带队的队伍将被解散，无法继续互动。',
      confirmLabel: '确认封禁',
    );
    if (!ok || !mounted) return;
    try {
      await adminStore.api.banUser(u.id);
      if (!mounted) return;
      showAdminToast(context, '已封禁 ${u.nickname}，账号已下线。');
      await Future.wait([_load(), adminStore.refreshOverview()]);
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    }
  }

  Future<void> _unban(AdminUserItem u) async {
    try {
      await adminStore.api.unbanUser(u.id);
      if (!mounted) return;
      showAdminToast(context, '已解除 ${u.nickname} 的封禁。');
      await _load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminToast(context, e.message);
    }
  }

  void _showDetail(AdminUserItem u) {
    showAdminDialog<void>(
      context,
      width: 480,
      child: Builder(builder: (ctx) {
        final c = ctx.c;
        Widget row(String k, String v) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(width: 84, child: Text(k, style: uiSans(size: 12, color: c.muted, height: 1.6))),
                  Expanded(child: Text(v, style: uiSans(size: 13, color: c.ink, height: 1.6))),
                ],
              ),
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogHead(
              eyebrow: '用户详情 · ${u.displayId}',
              title: u.nickname,
              sub: u.subtitle,
              onClose: () => Navigator.of(ctx).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  row('手机号', u.phone),
                  row('邮箱', (u.email != null && u.email!.isNotEmpty) ? u.email! : '未填写'),
                  row('状态', u.isBanned ? '已封禁' : '正常'),
                  row('新手引导', u.onboardingDone ? '已完成' : '未完成'),
                  row('注册时间', formatAdminTime(u.createdAt)),
                  row('最近活跃', formatAdminTime(u.lastActiveAt)),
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
    final rows = _users.map((u) {
      return [
        Text(u.displayId, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(avatarChar(u.nickname), tone: avatarToneForId(u.id)),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text(u.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        Text(u.phone, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        AdminStatusPill(u.isBanned ? '已封禁' : '正常', tone: u.isBanned ? 'bad' : 'ok'),
        Text(formatAdminDate(u.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => _showDetail(u)),
            const SizedBox(width: 6),
            if (u.isBanned)
              AdminButton('解封', kind: AdminButtonKind.soft, small: true, onTap: () => _unban(u))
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
          AdminPageHead(
            eyebrow: 'PEOPLE · 让每一次相遇都安心',
            title: '用户管理',
            sub: '找到一个人，再决定要不要请他暂时离开会客厅。封禁与解封都会即时生效。',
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
                      AdminSearchField(controller: _search, hint: '搜用户名、昵称或手机号', onChanged: _onSearchChanged),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            TextSpan(text: '共 $_total 位用户 · 当前展示 '),
                            TextSpan(text: '${_users.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 位'),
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
                  left: Text('共 $_total 位用户 · 当前显示 ${_users.length} 位'),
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
