import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../api/admin_api_exception.dart';
import '../state/admin_store.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkExistingSession());
  }

  Future<void> _checkExistingSession() async {
    final ok = await adminStore.initSession();
    if (ok && mounted) {
      Navigator.of(context).pushReplacementNamed('/');
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final u = _username.text.trim();
    if (u.isEmpty) {
      showAdminToast(context, '请先输入管理员用户名。');
      return;
    }
    if (_password.text.isEmpty) {
      showAdminToast(context, '请输入管理员密码。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await adminStore.login(u, _password.text);
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/');
      }
    } on AdminApiException catch (e) {
      if (mounted) {
        showAdminToast(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        showAdminToast(context, '登录失败，请稍后重试。');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.bg,
      body: Row(
        children: [
          Expanded(flex: 9, child: _brand(context)),
          Expanded(flex: 11, child: _panel(context)),
        ],
      ),
    );
  }

  Widget _brand(BuildContext context) {
    final c = context.c;
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A2A50), Color(0xFF111D34), Color(0xFF0C1629)],
          stops: [0, 0.56, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -122,
            right: -132,
            child: Container(
              width: 460,
              height: 460,
              decoration: const BoxDecoration(color: Color(0xFFFFD34E), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: -140,
            bottom: -238,
            child: Transform.rotate(
              angle: -10 * math.pi / 180,
              child: Container(
                width: 680,
                height: 440,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 46),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(48, 44, 48, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AdminLogo(size: 42),
                    const SizedBox(width: 11),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('UniLink', style: uiSans(size: 18, weight: FontWeight.w800, color: kSideInk, height: 1.25, letterSpacing: -0.36)),
                        const SizedBox(height: 2),
                        Text('日光会客厅 · 管理后台', style: uiSans(size: 12, color: kSideMuted, height: 1.4, letterSpacing: 0.96)),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KEEP THE ROOM WARM', style: uiSans(size: 12, weight: FontWeight.w800, color: const Color(0xFFFFD34E), height: 1.5, letterSpacing: 1.56)),
                      const SizedBox(height: 13),
                      Text('照看这间\n会客厅。', style: uiSerif(size: 44, weight: FontWeight.w900, color: const Color(0xFFFFFAF0), height: 1.24, letterSpacing: -1.76)),
                      const SizedBox(height: 17),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 390),
                        child: Text('举报、用户、内容与队伍都在这里。每一次处理，都是为了让下一次打招呼更安心。', style: uiSans(size: 14, color: const Color(0xFFB6C0D4), height: 1.85)),
                      ),
                      const SizedBox(height: 42),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(top: 20),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: kSideLine))),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: c.sage,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: c.sage.withValues(alpha: 0.18), spreadRadius: 4)],
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text('仅限平台授权人员使用 · 所有处理都会留下记录', style: uiSans(size: 12, color: const Color(0xFF8D9BB5), height: 1.6)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final c = context.c;
    return Container(
      color: c.bg,
      alignment: Alignment.center,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 48),
        child: SizedBox(
          width: 410,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ADMIN CONSOLE', style: uiSans(size: 12, weight: FontWeight.w800, color: c.primarySoftInk, height: 1.5, letterSpacing: 1.44)),
            const SizedBox(height: 9),
            Text('管理员登录', style: uiSerif(size: 32, weight: FontWeight.w900, color: c.ink, height: 1.28, letterSpacing: -1.12)),
            const SizedBox(height: 9),
            Text('用平台分配的后台账号，进入今天的值班台。', style: uiSans(size: 13, color: c.muted, height: 1.7)),
            const SizedBox(height: 25),
            _field(context, '用户名', _username, '输入管理员用户名', false),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('密码', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                    const Spacer(),
                    Text('区分大小写', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
                const SizedBox(height: 7),
                _textInput(
                  context,
                  _password,
                  '输入管理员密码',
                  obscure: _obscure,
                  onSubmitted: (_) => _submit(),
                  suffix: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: AdminIcon(_obscure ? 'eye-outline' : 'eye-off-outline', size: 19, color: c.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            AdminButton(
              _submitting ? '正在登录…' : '进入后台',
              kind: AdminButtonKind.primary,
              icon: _submitting ? null : 'arrow-right-outline',
              block: true,
              disabled: _submitting,
              height: 46,
              onTap: _submit,
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Text('忘记密码？', style: uiSans(size: 12, color: c.muted, height: 1.6)),
                const Spacer(),
                Text('请联系平台负责人重置', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.6)),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: c.lineStrong),
              ),
              child: Text('仅管理员（ADMIN）账号可登录控制台，普通用户将被自动拒绝。', style: uiSans(size: 12, color: c.ink2, height: 1.65)),
            ),
            const SizedBox(height: 39),
            Container(
              padding: const EdgeInsets.only(top: 17),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: Text('UniLink 管理后台 · v1.0.0\n与 App 主站隔离，仅处理平台治理事务。', style: uiSans(size: 12, color: c.muted, height: 1.7)),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String label, TextEditingController ctrl, String hint, bool obscure) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
        const SizedBox(height: 7),
        _textInput(context, ctrl, hint, obscure: obscure),
      ],
    );
  }

  Widget _textInput(
    BuildContext context,
    TextEditingController ctrl,
    String hint, {
    bool obscure = false,
    Widget? suffix,
    ValueChanged<String>? onSubmitted,
  }) {
    final c = context.c;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: c.lineStrong),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: c.primary),
    );
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        maxLines: 1,
        textAlignVertical: TextAlignVertical.center,
        onSubmitted: onSubmitted,
        style: uiSans(size: 13, color: c.ink, height: 1.5),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: uiSans(size: 13, color: const Color(0xFFAAA695), height: 1.5),
          filled: true,
          fillColor: c.surface,
          constraints: const BoxConstraints.tightFor(height: 46),
          contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 0),
          suffixIcon: suffix,
          suffixIconConstraints: const BoxConstraints.tightFor(width: 44, height: 46),
          border: border,
          enabledBorder: border,
          focusedBorder: focusedBorder,
        ),
      ),
    );
  }
}
