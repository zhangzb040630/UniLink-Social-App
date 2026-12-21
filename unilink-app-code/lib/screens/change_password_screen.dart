import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _show = [false, false, false];

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_old.text.isEmpty) {
      showUniToast(context, '先输入当前密码。');
      return;
    }
    if (_new.text.length < 8 || _new.text.length > 20) {
      showUniToast(context, '新密码需要 8–20 位。');
      return;
    }
    if (_new.text != _confirm.text) {
      showUniToast(context, '两次输入的新密码不一致。');
      return;
    }
    showUniToast(context, '新密码已保存，下次登录请使用新密码。');
    Navigator.of(context).maybePop();
  }

  Widget _passwordField(BuildContext context, String label, TextEditingController ctrl, int i, {String? hint}) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 7),
        UniTextField(
          controller: ctrl,
          hint: hint!,
          obscureText: !_show[i],
          maxLength: 20,
          suffix: IconButton(
            onPressed: () => setState(() => _show[i] = !_show[i]),
            icon: AppIcon(_show[i] ? 'eye-off-outline' : 'eye-outline', size: 20, color: c.muted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '修改密码', onBack: () => Navigator.of(context).pushReplacementNamed('/settings')),
            Text(
              '换一个新密码，给自己加一层安心。\n改完以后，下一次登录请使用新密码。',
              style: uiSans(size: 14, color: c.ink2, height: 1.7),
            ),
            const SizedBox(height: 14),
            _passwordField(context, '当前密码', _old, 0, hint: '输入现在的密码'),
            const SizedBox(height: 14),
            _passwordField(context, '新密码', _new, 1, hint: '设置 8–20 位新密码'),
            const SizedBox(height: 5),
            Text('8–20 位，建议同时包含字母和数字。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
            const SizedBox(height: 14),
            _passwordField(context, '再输入一次新密码', _confirm, 2, hint: '和新密码保持一致'),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: AppIcon('shield-check-outline', size: 17, color: c.primarySoftInk),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '不要和其他网站用同一个密码。改完后，其他设备上的登录会失效。',
                      style: uiSans(size: 12, color: c.muted, height: 1.65),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: UniButton('保存新密码', block: true, trailingIcon: 'check-outline', onTap: _submit),
            ),
          ],
        ),
      ),
    );
  }
}
