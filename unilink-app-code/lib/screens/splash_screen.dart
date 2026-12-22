import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/providers/session_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final authState = await ref.read(sessionProvider.notifier).bootstrap();
    if (!mounted || _navigated) return;
    _navigated = true;
    final target = switch (authState.status) {
      AuthStatus.authenticated => '/plaza',
      AuthStatus.needsOnboarding => '/onboarding',
      _ => '/login',
    };
    Navigator.of(context).pushReplacementNamed(target);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const UniLogo(size: 36),
                const SizedBox(width: 9),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UniLink',
                      style: uiSans(
                        size: 18,
                        weight: FontWeight.w800,
                        color: c.ink,
                        height: 1.15,
                        letterSpacing: -0.45,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '日光会客厅',
                      style: uiSans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: c.muted,
                        height: 1.3,
                        letterSpacing: 0.48,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Kicker('A PLACE TO SAY HELLO'),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                style: uiSerif(
                  size: 32,
                  weight: FontWeight.w900,
                  color: c.ink,
                  height: 1.2,
                  letterSpacing: -1.28,
                ),
                children: [
                  const TextSpan(text: '有空，'),
                  TextSpan(
                    text: '一起呀。',
                    style: TextStyle(
                      backgroundColor: c.sun.withValues(alpha: 0.9),
                      foreground: Paint()
                        ..style = PaintingStyle.fill
                        ..color = c.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '把想做的事说出来，\n同频的人会举手。',
              style: uiSans(size: 16, color: c.ink2, height: 1.75),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_navigated) return;
                  _navigated = true;
                  Navigator.of(context).pushReplacementNamed('/login');
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF547DF0)],
                        stops: [0, 0.56, 1],
                      ),
                      boxShadow: c.shadowMd,
                    ),
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          top: -58,
                          right: -34,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              color: c.sun,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: c.sun.withValues(alpha: 0.15), spreadRadius: 19),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: -44,
                          bottom: -88,
                          child: Transform.rotate(
                            angle: -10 * math.pi / 180,
                            child: Container(
                              width: 340,
                              height: 200,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 22),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 20,
                          left: 20,
                          child: Text(
                            'WELCOME IN / 欢迎来坐',
                            style: uiSans(
                              size: 12,
                              weight: FontWeight.w700,
                              color: const Color(0xFFFFF9ED),
                              height: 1.5,
                              letterSpacing: 1.44,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          bottom: 18,
                          child: Text(
                            '先坐会儿，\n不着急。',
                            style: uiSerif(
                              size: 28,
                              weight: FontWeight.w800,
                              color: const Color(0xFFFFF9ED),
                              height: 1.16,
                              letterSpacing: -0.7,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 56,
                          right: 22,
                          child: Transform.rotate(
                            angle: 3.5 * math.pi / 180,
                            child: PaperCard(
                              tape: true,
                              padding: const EdgeInsets.fromLTRB(14, 19, 14, 13),
                              child: SizedBox(
                                width: 142,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '“今天也有人在等一个搭子。”',
                                      style: uiSerif(
                                        size: 16,
                                        weight: FontWeight.w700,
                                        color: c.ink,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '日光会客厅的小纸条',
                                      style: uiSans(
                                        size: 12,
                                        weight: FontWeight.w500,
                                        color: c.muted,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: c.primary.withValues(alpha: [1.0, 0.72, 0.45][i]),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                Text(
                  '正在为你开门…',
                  style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
