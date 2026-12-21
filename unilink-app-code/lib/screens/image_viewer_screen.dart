import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({super.key});
  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  static const _items = [
    ('market', '早市摊位', '2 小时前 · 早市摊位'),
    ('green', '早市里的绿植', '2 小时前 · 早市里的绿植'),
    ('cream', '暖色灯光下的摊位', '2 小时前 · 暖色灯光下的摊位'),
  ];
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildUniTheme(Brightness.dark),
      child: Builder(builder: (context) {
        final c = context.c;
        const light = Color(0xFFF7F1E4);
        const muted = Color(0xFFA6B1C7);
        final current = _items[_index];
        return UniScaffold(
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.0),
                radius: 1.35,
                colors: [Color(0xFF1A2C4A), Color(0xFF0E172B), Color(0xFF0B1323)],
                stops: [0, 0.58, 1],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
                    child: Row(
                      children: [
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).pushReplacementNamed('/post-detail'),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xC7152039),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0x38F7F1E4)),
                            ),
                            child: const AppIcon('x-outline', size: 23, color: light),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xB8152039),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0x26F7F1E4)),
                          ),
                          child: Text(
                            '${_index + 1} / 3',
                            style: uiSans(size: 12, weight: FontWeight.w600, color: light, height: 1.5, letterSpacing: 0.48),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.36), blurRadius: 50, offset: const Offset(0, 24))],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _index == 0 ? const _MarketViewerArt() : ArtPanel(current.$1, radius: 24),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 1, 4, 10),
                    child: Row(
                      children: [
                        const Avatar('周', tone: 'coral', size: 34),
                        const SizedBox(width: 9),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('周姨', style: uiSans(size: 14, weight: FontWeight.w700, color: light, height: 1.45)),
                            const SizedBox(height: 1),
                            Text(current.$3, style: uiSans(size: 12, color: muted, height: 1.5)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _items.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: GestureDetector(
                              onTap: () => setState(() => _index = i),
                              child: Opacity(
                                opacity: _index == i ? 1 : 0.55,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(color: _index == i ? c.sun : Colors.transparent, width: 2),
                                  ),
                                  child: ArtPanel(_items[i].$1, radius: 11),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MarketViewerArt extends StatelessWidget {
  const _MarketViewerArt();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF7DFAB), Color(0xFFEDBD75), Color(0xFFB56449)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: -h * 0.1,
            right: -w * 0.22,
            width: w * 0.78,
            height: h * 0.57,
            child: DecoratedBox(
              decoration: const BoxDecoration(color: Color(0xFFFFD34E), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: w * 0.07,
            right: w * 0.07,
            bottom: h * 0.09,
            height: h * 0.27,
            child: ClipPath(
              clipper: _TentClipper(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  Expanded(flex: 22, child: ColoredBox(color: Color(0xFFB65139))),
                  Expanded(flex: 5, child: ColoredBox(color: Color(0xFFFFF4DD))),
                  Expanded(flex: 27, child: ColoredBox(color: Color(0xFF2F5D50))),
                  Expanded(flex: 6, child: ColoredBox(color: Color(0xFFFFF4DD))),
                  Expanded(flex: 28, child: ColoredBox(color: Color(0xFFE4AE4A))),
                  Expanded(flex: 12, child: ColoredBox(color: Color(0xFFFFF4DD))),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _TentClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, size.height * 0.24)
      ..lineTo(size.width * 0.18, size.height * 0.08)
      ..lineTo(size.width * 0.28, size.height * 0.22)
      ..lineTo(size.width * 0.46, 0)
      ..lineTo(size.width * 0.56, size.height * 0.20)
      ..lineTo(size.width * 0.73, size.height * 0.07)
      ..lineTo(size.width, size.height * 0.26)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _TentClipper oldClipper) => false;
}
