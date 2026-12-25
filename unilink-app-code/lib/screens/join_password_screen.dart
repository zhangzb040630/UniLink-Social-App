import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class JoinPasswordScreen extends ConsumerStatefulWidget {
  const JoinPasswordScreen({super.key});
  @override
  ConsumerState<JoinPasswordScreen> createState() => _JoinPasswordScreenState();
}

class _JoinPasswordScreenState extends ConsumerState<JoinPasswordScreen> {
  final _password = TextEditingController();
  JoinPasswordArgs? _args;
  bool _initialized = false;
  bool _obscure = true;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is JoinPasswordArgs) {
        _args = args;
      }
    }
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final args = _args;
    if (args == null || _submitting) return;
    final p = _password.text;
    if (p.length < 6 || p.length > 20) {
      showUniToast(context, '队伍密码需要 6–20 位，向队长再确认一下。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(teamRepositoryProvider).joinTeam(args.teamId, password: p);
      if (!mounted) return;
      showUniToast(context, '密码正确，已加入队伍。');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '验证失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final args = _args;
    final title = args?.teamTitle ?? '输入队伍密码';

    return UniScaffold(
      homeBar: false,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TopNav(title: '队伍详情', onBack: () => Navigator.of(context).pop(false)),
                  _ghostCover(context),
                  const SizedBox(height: 14),
                  Text(title, style: uiSans(size: 20, weight: FontWeight.w700, color: c.ink, height: 1.35, letterSpacing: -0.4)),
                ],
              ),
            ),
          ),
          Positioned.fill(child: ColoredBox(color: c.scrim)),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(28)), boxShadow: c.shadowMd),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(999)))),
                      const SizedBox(height: 16),
                      UniSheetHeader(
                        title: '输入队伍密码',
                        subtitle: title,
                        onClose: () => Navigator.of(context).pop(false),
                      ),
                      Container(
                        width: 46,
                        height: 46,
                        margin: const EdgeInsets.only(bottom: 13),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(15)),
                        child: AppIcon('lock-outline', size: 23, color: c.primarySoftInk),
                      ),
                      const FieldLabel('队伍密码'),
                      const SizedBox(height: 7),
                      UniTextField(
                        controller: _password,
                        hint: '输入队伍密码',
                        obscureText: _obscure,
                        maxLength: 20,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: AppIcon(_obscure ? 'eye-outline' : 'eye-off-outline', size: 20, color: c.muted),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('向队长要一串 6–20 位的队伍密码。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: UniButton(
                              '再想想',
                              kind: UniButtonKind.secondary,
                              disabled: _submitting,
                              onTap: () => Navigator.of(context).pop(false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: UniButton(
                              _submitting ? '验证中…' : '验证并入队',
                              disabled: _submitting || args == null,
                              onTap: _submit,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const UniBottomSafeGap(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ghostCover(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 168,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
                    stops: [0, 0.54, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -40,
              right: -24,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  color: c.sun,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.16), spreadRadius: 15)],
                ),
              ),
            ),
            Positioned(
              left: -38,
              bottom: -94,
              child: Transform.rotate(
                angle: -10 * math.pi / 180,
                child: Container(
                  width: 320,
                  height: 184,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 22),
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
