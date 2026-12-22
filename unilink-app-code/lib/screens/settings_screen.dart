import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/providers/session_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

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
            TopNav(title: '设置', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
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
                  onTap: () => showUniToast(context, '补填邮箱将在下一步接入。'),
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
                'UniLink · 日光会客厅 · v0.1.0\n界面原型 · 演示数据',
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
