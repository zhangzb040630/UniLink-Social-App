import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({super.key});
  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  List<String> _urls = const [];
  int _index = 0;
  PageController? _pageController;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ImageViewerArgs) {
        _urls = args.imageUrls.where((e) => e.trim().isNotEmpty).toList();
        if (_urls.isNotEmpty) {
          _index = args.initialIndex.clamp(0, _urls.length - 1);
        }
      }
      _pageController = PageController(initialPage: _index);
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildUniTheme(Brightness.dark),
      child: Builder(builder: (context) {
        final c = context.c;
        const light = Color(0xFFF7F1E4);
        const muted = Color(0xFFA6B1C7);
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
                          onTap: () => Navigator.of(context).maybePop(),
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
                        if (_urls.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xB8152039),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: const Color(0x26F7F1E4)),
                            ),
                            child: Text(
                              '${_index + 1} / ${_urls.length}',
                              style: uiSans(size: 12, weight: FontWeight.w600, color: light, height: 1.5, letterSpacing: 0.48),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _urls.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIcon('photo-outline', size: 42, color: muted),
                                const SizedBox(height: 10),
                                Text('暂时没有可查看的图片', style: uiSans(size: 14, color: muted)),
                                const SizedBox(height: 16),
                                UniButton(
                                  '返回',
                                  kind: UniButtonKind.secondary,
                                  small: true,
                                  onTap: () => Navigator.of(context).maybePop(),
                                ),
                              ],
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PageView.builder(
                              controller: _pageController,
                              itemCount: _urls.length,
                              onPageChanged: (i) => setState(() => _index = i),
                              itemBuilder: (context, i) {
                                final resolved = AppConfig.resolveMediaUrl(_urls[i]);
                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    color: const Color(0xFF152039),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.36),
                                        blurRadius: 50,
                                        offset: const Offset(0, 24),
                                      ),
                                    ],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InteractiveViewer(
                                    minScale: 1,
                                    maxScale: 4,
                                    child: Center(
                                      child: Image.network(
                                        resolved,
                                        fit: BoxFit.contain,
                                        width: double.infinity,
                                        height: double.infinity,
                                        loadingBuilder: (context, child, progress) {
                                          if (progress == null) return child;
                                          return const Center(
                                            child: CircularProgressIndicator(strokeWidth: 2.2, color: light),
                                          );
                                        },
                                        errorBuilder: (_, _, _) => Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const AppIcon('photo-outline', size: 42, color: muted),
                                            const SizedBox(height: 8),
                                            Text('图片加载失败', style: uiSans(size: 13, color: muted)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                  if (_urls.length > 1)
                    SizedBox(
                      height: 70,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(bottom: 12),
                        shrinkWrap: true,
                        itemCount: _urls.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final resolved = AppConfig.resolveMediaUrl(_urls[i]);
                          final active = _index == i;
                          return GestureDetector(
                            onTap: () {
                              _pageController?.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              );
                            },
                            child: Opacity(
                              opacity: active ? 1 : 0.55,
                              child: Container(
                                width: 56,
                                height: 56,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: active ? c.sun : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: Image.network(
                                    resolved,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      color: const Color(0xFF22304C),
                                      alignment: Alignment.center,
                                      child: const AppIcon('photo-outline', size: 18, color: muted),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
