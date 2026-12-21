import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OnboardingFlowScreen extends StatefulWidget {
  const OnboardingFlowScreen({super.key});
  @override
  State<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends State<OnboardingFlowScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = [
    (
      '把想做的事，\n先说出来。',
      '想夜跑、想逛早市，或只是想找人吃顿饭，都可以轻轻发出来。',
      'assets/svgs/onboarding-1.svg',
    ),
    (
      '同频的人，\n会举手。',
      '不用把每个人都请进会客厅。聊得来，再慢慢认识。',
      'assets/svgs/onboarding-2.svg',
    ),
    (
      '从小局开始，\n慢慢熟悉。',
      '一起跑一段、逛一次早市，比隔着屏幕更容易认识彼此。',
      'assets/svgs/onboarding-3.svg',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) {
    _controller.animateToPage(
      i,
      duration: const Duration(milliseconds: 360),
      curve: const Cubic(0.22, 1, 0.36, 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 9, bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Kicker('第一次来 · 慢慢坐'),
                  Text(
                    '先坐一会儿，\n再慢慢认识。',
                    style: uiSerif(
                      size: 32,
                      weight: FontWeight.w900,
                      color: c.ink,
                      height: 1.28,
                      letterSpacing: -0.96,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '左右滑一滑，看看这里怎么用。',
                    style: uiSans(size: 16, color: c.muted, height: 1.65),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: c.line),
                  boxShadow: c.shadowSm,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => _index = i),
                        itemBuilder: (context, i) {
                          final s = _slides[i];
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(26, 22, 26, 17),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SvgPicture.asset(s.$3, width: 190, height: 140),
                                const SizedBox(height: 16),
                                Text(
                                  s.$1,
                                  textAlign: TextAlign.center,
                                  style: uiSerif(
                                    size: 24,
                                    weight: FontWeight.w800,
                                    color: c.ink,
                                    height: 1.42,
                                    letterSpacing: -0.48,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 268),
                                  child: Text(
                                    s.$2,
                                    textAlign: TextAlign.center,
                                    style: uiSans(size: 14, color: c.muted, height: 1.75),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      height: 68,
                      padding: const EdgeInsets.only(left: 8, right: 15),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        children: [
                          Transform.translate(
                            offset: const Offset(-10, 0),
                            child: Row(
                              children: [
                                for (var i = 0; i < _slides.length; i++)
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _go(i),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Center(
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 320),
                                          curve: Curves.easeOutBack,
                                          width: i == _index ? 18 : 6,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: i == _index
                                                ? c.primary
                                                : c.ink.withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          UniButton(
                            _index == _slides.length - 1 ? '立即开启' : '下一步',
                            kind: _index == _slides.length - 1
                                ? UniButtonKind.success
                                : UniButtonKind.primary,
                            onTap: () {
                              if (_index == _slides.length - 1) {
                                Navigator.of(context).pushReplacementNamed('/onboarding');
                              } else {
                                _go(_index + 1);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '左右滑动，或点「下一步」。三页之后就可以开始了。',
              textAlign: TextAlign.center,
              style: uiSans(size: 12, color: c.muted, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
