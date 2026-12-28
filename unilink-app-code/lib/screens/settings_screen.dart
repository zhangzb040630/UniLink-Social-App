import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openEmailSheet(BuildContext context, WidgetRef ref, String? currentEmail) async {
    await showUniSheet(
      context,
      _EmailEditSheet(
        initialEmail: currentEmail ?? '',
        onSave: (mail) async {
          final updated = await ref.read(userRepositoryProvider).updateEmail(mail);
          ref.read(sessionProvider.notifier).setUser(updated);
          if (context.mounted) showUniToast(context, '邮箱已更新。');
        },
      ),
    );
  }

  void _openLogout(BuildContext context, WidgetRef ref) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '要离开会客厅吗？',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('再坐会儿', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('退出登录', kind: UniButtonKind.danger, onTap: () async {
                  await ref.read(sessionProvider.notifier).logout();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                  }
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final user = ref.watch(sessionProvider).user;
    final emailText = (user?.email != null && user!.email!.isNotEmpty)
        ? user.email!
        : '未填写 · 去补填';
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '设置', onBack: () => Navigator.of(context).maybePop()),
            const SectionTitle('账号', padding: EdgeInsets.only(top: 1, bottom: 10)),
            UniListCard(
              children: [
                UniListRow(leading: SizedBox(width: 24, height: 28, child: AppIcon('user-outline', size: 20, color: c.muted)), title: '登录账号', subtitle: user?.username ?? '—', minHeight: 68),
                UniListRow(leading: SizedBox(width: 24, height: 28, child: AppIcon('device-mobile-outline', size: 20, color: c.muted)), title: '手机号', subtitle: maskPhone(user?.phone), minHeight: 68),
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('mail-outline', size: 20, color: c.muted)),
                  title: '邮箱',
                  subtitle: emailText,
                  minHeight: 68,
                  onTap: () => _openEmailSheet(context, ref, user?.email),
                ),
              ],
            ),
            const SectionTitle('账号与边界', padding: EdgeInsets.only(top: 24, bottom: 10)),
            UniListCard(
              children: [
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('lock-outline', size: 20, color: c.muted)),
                  title: '修改密码',
                  minHeight: 60,
                  onTap: () => Navigator.of(context).pushNamed('/change-password'),
                ),
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('shield-check-outline', size: 20, color: c.muted)),
                  title: '黑名单',
                  minHeight: 60,
                  onTap: () => Navigator.of(context).pushNamed('/blacklist'),
                ),
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('logout-outline', size: 20, color: c.danger)),
                  title: '退出登录',
                  titleColor: c.danger,
                  minHeight: 60,
                  onTap: () => _openLogout(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Center(
              child: Text(
                'UniLink · 日光会客厅 · v1.0.0',
                textAlign: TextAlign.center,
                style: uiSans(size: 12, color: c.muted, height: 1.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmailEditSheet extends StatefulWidget {
  final String initialEmail;
  final Future<void> Function(String email) onSave;
  const _EmailEditSheet({required this.initialEmail, required this.onSave});

  @override
  State<_EmailEditSheet> createState() => _EmailEditSheetState();
}

class _EmailEditSheetState extends State<_EmailEditSheet> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final mail = _ctrl.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      showUniToast(context, '请输入正确的邮箱格式。');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.onSave(mail);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, '保存失败，请重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        UniSheetHeader(
          title: '绑定 / 修改邮箱',
          subtitle: '用于接收重要账号通知。',
          onClose: () => Navigator.of(context).pop(),
        ),
        UniTextField(
          controller: _ctrl,
          hint: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: UniButton(
                '取消',
                kind: UniButtonKind.secondary,
                disabled: _saving,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniButton(
                _saving ? '正在保存…' : '保存邮箱',
                disabled: _saving,
                onTap: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
