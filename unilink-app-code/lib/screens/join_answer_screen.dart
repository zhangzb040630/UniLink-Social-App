import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class JoinAnswerScreen extends StatefulWidget {
  const JoinAnswerScreen({super.key});
  @override
  State<JoinAnswerScreen> createState() => _JoinAnswerScreenState();
}

class _JoinAnswerScreenState extends State<JoinAnswerScreen> {
  final _answer = TextEditingController();

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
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
                  const TopNav(title: '队伍详情'),
                  _ghostCover(context),
                  const SizedBox(height: 14),
                  Text('周六早市慢逛队', style: uiSans(size: 20, weight: FontWeight.w700, color: c.ink, height: 1.35, letterSpacing: -0.4)),
                  const SizedBox(height: 4),
                  Text('周姨带队 · 不赶时间，新手也欢迎', style: uiSans(size: 13, color: c.muted, height: 1.65)),
                ],
              ),
            ),
          ),
          Positioned.fill(child: ColoredBox(color: c.scrim)),
          Align(
            alignment: Alignment.bottomCenter,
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
                      subtitle: '周六早市慢逛队 · 队长 周姨',
                      onClose: () => Navigator.of(context).pushReplacementNamed('/teams'),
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
                          Text('“你想在早市里慢慢看什么？”', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.6)),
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
                        Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pushReplacementNamed('/teams'))),
                        const SizedBox(width: 10),
                        Expanded(
                          child: UniButton('提交申请', onTap: () {
                            if (_answer.text.trim().isEmpty) {
                              showUniToast(context, '写一句真实的想法，队长才看得见你。');
                              return;
                            }
                            showUniToast(context, '申请已提交，等队长回应。');
                            Navigator.of(context).pushReplacementNamed('/teams');
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const HomeBar(),
                  ],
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
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: c.sun, borderRadius: BorderRadius.circular(999)),
                child: Text('周六 09:00', style: uiSans(size: 12, weight: FontWeight.w700, color: c.sunInk, height: 1.4)),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 13,
              child: Text('早市\n慢慢逛', style: uiSerif(size: 28, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1.1, letterSpacing: -0.56)),
            ),
          ],
        ),
      ),
    );
  }
}
