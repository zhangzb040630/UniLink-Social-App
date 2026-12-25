import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../features/auth/providers/session_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _submitting = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final u = _username.text.trim();
    if (!RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch(u)) {
      showUniToast(context, '用户名需要 3–20 位字母、数字或下划线。');
      return;
    }
    if (_password.text.length < 8 || _password.text.length > 20) {
      showUniToast(context, '密码需要 8–20 位。');
      return;
    }
    if (_password.text != _confirm.text) {
      showUniToast(context, '两次输入的密码不一致。');
      return;
    }
    if (!RegExp(r'^1\d{10}$').hasMatch(_phone.text.trim())) {
      showUniToast(context, '请输入 11 位手机号。');
      return;
    }
    final mail = _email.text.trim();
    if (mail.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      showUniToast(context, '邮箱格式看起来不太对。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(sessionProvider.notifier).register(
            username: u,
            password: _password.text,
            phone: _phone.text.trim(),
            email: mail.isEmpty ? null : mail,
          );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/onboarding-flow', (_) => false);
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '注册失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
            TopNav(
              title: '创建账号',
              onBack: () {
                final nav = Navigator.of(context);
                if (nav.canPop()) {
                  nav.pop();
                } else {
                  nav.pushReplacementNamed('/login');
                }
              },
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.surface, c.surface2],
                  ),
                  border: Border.all(color: c.line),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -62,
                      right: -38,
                      child: Container(
                        width: 144,
                        height: 144,
                        decoration: BoxDecoration(color: c.sunSoft, shape: BoxShape.circle),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Kicker('JOIN THE COMMONS'),
                          const SizedBox(height: 3),
                          RichText(
                            text: TextSpan(
                              style: uiSerif(
                                size: 32,
                                weight: FontWeight.w900,
                                color: c.ink,
                                height: 1.22,
                                letterSpacing: -1.12,
                              ),
                              children: [
                                const TextSpan(text: '给会客厅\n留个'),
                                TextSpan(text: '名字。', style: TextStyle(color: c.primary)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '用户名、密码和手机号就可以开始；邮箱可以以后再补。',
                            style: uiSans(size: 13, color: c.ink2, height: 1.7),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _field(
              context,
              '用户名',
              UniTextField(
                controller: _username,
                hint: '3–20 位字母、数字或下划线',
                maxLength: 20,
              ),
            ),
            const SizedBox(height: 13),
            _field(
              context,
              '密码',
              UniTextField(
                controller: _password,
                hint: '设置 8–20 位密码',
                maxLength: 20,
                obscureText: _obscure1,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure1 = !_obscure1),
                  icon: AppIcon(_obscure1 ? 'eye-outline' : 'eye-off-outline', size: 20, color: c.muted),
                ),
              ),
            ),
            const SizedBox(height: 13),
            _field(
              context,
              '再输入一次密码',
              UniTextField(
                controller: _confirm,
                hint: '和上面的密码保持一致',
                maxLength: 20,
                obscureText: _obscure2,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure2 = !_obscure2),
                  icon: AppIcon(_obscure2 ? 'eye-outline' : 'eye-off-outline', size: 20, color: c.muted),
                ),
              ),
            ),
            const SizedBox(height: 13),
            _field(
              context,
              '手机号',
              UniTextField(
                controller: _phone,
                hint: '输入 11 位手机号',
                maxLength: 11,
                keyboardType: TextInputType.phone,
              ),
              hint: '· 必填',
            ),
            const SizedBox(height: 13),
            _field(
              context,
              '邮箱',
              UniTextField(
                controller: _email,
                hint: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
              ),
              hint: '· 选填',
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: UniButton(
                _submitting ? '正在注册…' : '注册并继续',
                block: true,
                disabled: _submitting,
                trailingIcon: _submitting ? null : 'arrow-right-outline',
                onTap: _submit,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('已经有账号了？', style: uiSans(size: 13, color: c.muted, height: 1.6)),
                  InkWell(
                    onTap: () {
                      final nav = Navigator.of(context);
                      if (nav.canPop()) {
                        nav.pop();
                      } else {
                        nav.pushReplacementNamed('/login');
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                      child: Text(
                        '返回登录',
                        style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String label, Widget field, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, hint: hint),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}
