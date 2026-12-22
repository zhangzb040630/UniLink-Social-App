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
    final ctrl = TextEditingController(text: currentEmail ?? '');
    var saving = false;
    await showUniSheet(
      context,
      StatefulBuilder(builder: (ctx, setLocal) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            UniSheetHeader(
              title: '绑定 / 修改邮箱',
              subtitle: '用于接收重要账号通知。',
              onClose: () => Navigator.of(ctx).pop(),
            ),
            UniTextField(
              controller: ctrl,
              hint: 'name@example.com',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(ctx).pop()),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: UniButton(
                    saving ? '正在保存…' : '保存邮箱',
                    disabled: saving,
                    onTap: () async {
                      final mail = ctrl.text.trim();
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
                        showUniToast(ctx, '请输入正确的邮箱格式。');
                        return;
                      }
                      setLocal(() => saving = true);
                      try {
                        final updated = await ref.read(userRepositoryProvider).updateEmail(mail);
                        ref.read(sessionProvider.notifier).setUser(updated);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) showUniToast(context, '邮箱已更新。');
                      } on ApiException catch (e) {
                        setLocal(() => saving = false);
                        if (ctx.mounted) showUniToast(ctx, e.message);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
    ctrl.dispose();
  }

  void _openLogout(BuildContext context, WidgetRef ref) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '要离开会客厅吗？',
            subtitle: '退出后，下次回来再登录就好。',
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
                UniListRow(leading: SizedBox(width: 24, height: 28, child: AppIcon('user-outline', size: 20, color: c.muted)), title: '用户名', subtitle: user?.username ?? '—', minHeight: 68),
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
                  subtitle: '定期换一个更安心的密码',
                  minHeight: 68,
                  onTap: () => Navigator.of(context).pushNamed('/change-password'),
                ),
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('shield-check-outline', size: 20, color: c.muted)),
                  title: '黑名单',
                  subtitle: '看看被你挡在门外的人',
                  minHeight: 68,
                  onTap: () => Navigator.of(context).pushNamed('/blacklist'),
                ),
                UniListRow(
                  leading: SizedBox(width: 24, height: 28, child: AppIcon('logout-outline', size: 20, color: c.danger)),
                  title: '退出登录',
                  subtitle: '下次回来，再慢慢认识',
                  titleColor: c.danger,
                  minHeight: 68,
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
