import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class JoinAnswerScreen extends ConsumerStatefulWidget {
  const JoinAnswerScreen({super.key});
  @override
  ConsumerState<JoinAnswerScreen> createState() => _JoinAnswerScreenState();
}

class _JoinAnswerScreenState extends ConsumerState<JoinAnswerScreen> {
  final _answer = TextEditingController();
  JoinAnswerArgs? _args;
  bool _initialized = false;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is JoinAnswerArgs) {
        _args = args;
      }
    }
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final args = _args;
    if (args == null || _submitting) return;
    final text = _answer.text.trim();
    if (text.isEmpty || text.length > 200) {
      showUniToast(context, '请填写 1–200 字的回答，队长才看得见你。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(teamRepositoryProvider).createJoinRequest(args.teamId, text);
      if (!mounted) return;
      showUniToast(context, '申请已提交，等队长回应。');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '提交失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final args = _args;
    final title = args?.teamTitle ?? '队伍申请';
    final question = (args?.joinQuestion?.trim().isNotEmpty == true)
        ? args!.joinQuestion!.trim()
        : '写一句你想加入的理由吧。';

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
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: c.shadowMd,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(width: 40, height: 5, decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(999))),
                      ),
                      const SizedBox(height: 16),
                      UniSheetHeader(
                        title: '回答一个小问题',
                        subtitle: title,
                        onClose: () => Navigator.of(context).pop(false),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('队长的问题', style: uiSans(size: 12, weight: FontWeight.w700, color: c.ink2, height: 1.5, letterSpacing: 0.24)),
                            const SizedBox(height: 3),
                            Text('“$question”', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.6)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 13),
                      const FieldLabel('你的回答'),
                      const SizedBox(height: 7),
                      UniTextField(controller: _answer, hint: '不用写得很专业，真实就好。', maxLines: 4, maxLength: 200),
                      const SizedBox(height: 6),
                      Text('最多 200 字，提交后等队长回应。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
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
                              _submitting ? '提交中…' : '提交申请',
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
                    colors: [Color(0xFF2F5D50), Color(0xFF4B7E69), Color(0xFFE2AA51)],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -42,
              right: -24,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.86), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: -38,
              bottom: -98,
              child: Transform.rotate(
                angle: -8 * math.pi / 180,
                child: Container(
                  width: 300,
                  height: 178,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.17), width: 20),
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
