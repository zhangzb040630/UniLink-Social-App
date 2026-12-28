import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../features/auth/providers/session_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final username = _user.text.trim();
    if (username.isEmpty) {
      showUniToast(context, '先输入用户名。');
      return;
    }
    if (_pass.text.isEmpty) {
      showUniToast(context, '请输入密码。');
      return;
    }
    setState(() => _submitting = true);
    try {
      final user = await ref.read(sessionProvider.notifier).login(
            username: username,
            password: _pass.text,
          );
      if (!mounted) return;
      final nextRoute = user.onboardingDone ? '/plaza' : '/onboarding';
      Navigator.of(context).pushNamedAndRemoveUntil(nextRoute, (_) => false);
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '登录失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Row(
                children: [
                  const UniLogo(size: 38),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'UniLink',
                        style: uiSans(
                          size: 18,
                          weight: FontWeight.w800,
                          color: c.ink,
                          height: 1.25,
                          letterSpacing: -0.45,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '日光会客厅',
                        style: uiSans(
                          size: 12,
                          weight: FontWeight.w600,
                          color: c.muted,
                          height: 1.4,
                          letterSpacing: 0.48,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 238),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [c.surface, c.surface2],
                    ),
                    border: Border.all(color: c.line),
                    boxShadow: c.shadowSm,
                  ),
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        top: -52,
                        right: -42,
                        child: Container(
                          width: 184,
                          height: 184,
                          decoration: BoxDecoration(
                            color: c.sun,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: c.sunSoft, spreadRadius: 18)],
                          ),
                        ),
                      ),
                      Positioned(
                        top: -26,
                        right: -16,
                        child: Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: c.sunLine, width: 1.5),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 58,
                        child: Transform.rotate(
                          angle: 36 * math.pi / 180,
                          child: Container(width: 1.5, height: 144, color: c.sunLine),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Kicker('WELCOME BACK / 欢迎回来'),
                            const SizedBox(height: 6),
                            RichText(
                              text: TextSpan(
                                style: uiSerif(
                                  size: 32,
                                  weight: FontWeight.w900,
                                  color: c.ink,
                                  height: 1.24,
                                  letterSpacing: -1.12,
                                ),
                                children: [
                                  const TextSpan(text: '回来啦，\n去广场'),
                                  TextSpan(
                                    text: '坐坐。',
                                    style: TextStyle(color: c.primary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '不用先交换联系方式。\n把想做的事说出来，同频的人会举手。',
                              style: uiSans(size: 16, color: c.ink2, height: 1.75),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // .login-hero margin-bottom:20px 把表单整体往下推，不是放在表单之后
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('用户名'),
                      const SizedBox(height: 7),
                      UniTextField(controller: _user, hint: '输入你的用户名'),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: FieldLabel('密码')),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => showUniToast(context, '找回密码会在完整版本里开放。'),
                            child: SizedBox(
                              // .login-forgot 的 44px 高被上下 -8px 外边距抵消为 28px
                              height: 28,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Align(
                                  alignment: Alignment.center,
                                  child: Text(
                                    '忘记密码？',
                                    style: uiSans(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: c.primarySoftInk,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      UniTextField(
                        controller: _pass,
                        hint: '输入密码',
                        obscureText: _obscure,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: AppIcon(_obscure ? 'eye-outline' : 'eye-off-outline', size: 20, color: c.muted),
                        ),
                      ),
                    ],
                  ),
                  // .login-form gap 13 + .login-submit margin-top 3
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: UniButton(
                      _submitting ? '正在进入…' : '进广场看看',
                      block: true,
                      disabled: _submitting,
                      trailingIcon: _submitting ? null : 'arrow-right-outline',
                      onTap: _submit,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('第一次来？', style: uiSans(size: 13, color: c.muted, height: 1.5)),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.of(context).pushNamed('/register'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '去注册',
                          style: uiSans(
                            size: 14,
                            weight: FontWeight.w700,
                            color: c.primarySoftInk,
                            height: 1.4,
                          ),
                        ),
                        AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Transform.rotate(
              angle: -1.1 * math.pi / 180,
              child: PaperCard(
                tape: true,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: Text.rich(
                    TextSpan(
                      style: uiSans(size: 13, color: c.ink2, height: 1.75),
                      children: [
                        TextSpan(
                          text: '这里不催你说话。',
                          style: uiSans(
                            size: 13,
                            weight: FontWeight.w700,
                            color: c.ink,
                            height: 1.75,
                          ),
                        ),
                        const TextSpan(text: '\n先看看大家在找什么样的搭子，也可以只发一句“有空，一起呀”。'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
