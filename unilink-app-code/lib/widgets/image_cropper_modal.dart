import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/image_upload_validator.dart';
import '../theme.dart';
import 'common.dart';

export '../core/utils/image_upload_validator.dart'
    show kMaxPickedImageBytes, validatePickedImageBytes;

/// 单张上传大小上限（与后端一致：10 MB）。
const int kMaxUploadImageBytes = kMaxPickedImageBytes;

/// 裁剪框预览形状：矩形（封面/配图）或圆形（头像）。
enum UniCropShape { rect, round }

/// 兼容别名。
typedef CropShape = UniCropShape;

/// 裁剪比例预设选项。`aspectRatio == null` 表示使用原图比例。
class CropAspectOption {
  final String label;
  final double? aspectRatio;
  const CropAspectOption(this.label, this.aspectRatio);
}

/// 内容图片（动态配图 / 聊天发图）默认可选比例。
const List<CropAspectOption> kContentCropAspectOptions = [
  CropAspectOption('原图', null),
  CropAspectOption('1:1', 1.0),
  CropAspectOption('4:3', 4 / 3),
  CropAspectOption('16:9', 16 / 9),
];

/// 裁剪导出结果：标准 PNG 字节（带 PNG 魔数）与规范文件名。
class CroppedImageResult {
  final Uint8List bytes;
  final String filename;
  final int width;
  final int height;
  const CroppedImageResult({
    required this.bytes,
    required this.filename,
    required this.width,
    required this.height,
  });
}

/// 计算居中裁剪框矩形，宽高比严格等于 [aspectRatio]。
Rect computeCropViewportRect(
  Size stageSize,
  double aspectRatio, {
  double padding = 24.0,
}) {
  final safeAspect = aspectRatio <= 0 ? 1.0 : aspectRatio;
  final availW = math.max(1.0, stageSize.width - padding * 2);
  final availH = math.max(1.0, stageSize.height - padding * 2);
  double w = availW;
  double h = w / safeAspect;
  if (h > availH) {
    h = availH;
    w = h * safeAspect;
  }
  return Rect.fromCenter(
    center: Offset(stageSize.width / 2, stageSize.height / 2),
    width: w,
    height: h,
  );
}

/// 计算最小缩放倍率，保证原图始终完全铺满裁剪框不露黑边。
double computeMinCropScale(Size imageSize, Size cropSize) {
  if (imageSize.width <= 0 || imageSize.height <= 0) return 1.0;
  return math.max(
    cropSize.width / imageSize.width,
    cropSize.height / imageSize.height,
  );
}

/// 将拖拽偏移量钳制在安全范围内，避免裁剪框边缘露出空白。
Offset clampCropOffset({
  required Offset offset,
  required Size imageSize,
  required Size cropSize,
  required double scale,
}) {
  final maxX = math.max(0.0, (imageSize.width * scale - cropSize.width) / 2.0);
  final maxY = math.max(0.0, (imageSize.height * scale - cropSize.height) / 2.0);
  return Offset(
    offset.dx.clamp(-maxX, maxX),
    offset.dy.clamp(-maxY, maxY),
  );
}

/// 将屏幕裁剪框反算回原图像素坐标系下的矩形区域。
Rect computeCropSourceRect({
  required Size imageSize,
  required Rect cropRect,
  required double scale,
  required Offset offset,
}) {
  final imgW = imageSize.width;
  final imgH = imageSize.height;
  final safeScale = scale <= 0 ? 1.0 : scale;
  final drawLeft = cropRect.center.dx + offset.dx - imgW * safeScale / 2.0;
  final drawTop = cropRect.center.dy + offset.dy - imgH * safeScale / 2.0;

  final srcLeft = ((cropRect.left - drawLeft) / safeScale).clamp(0.0, imgW);
  final srcTop = ((cropRect.top - drawTop) / safeScale).clamp(0.0, imgH);
  final srcRight = ((cropRect.right - drawLeft) / safeScale).clamp(srcLeft, imgW);
  final srcBottom = ((cropRect.bottom - drawTop) / safeScale).clamp(srcTop, imgH);

  final srcW = math.max(1.0, math.min(srcRight - srcLeft, imgW));
  final srcH = math.max(1.0, math.min(srcBottom - srcTop, imgH));
  final clampedLeft = math.min(srcLeft, math.max(0.0, imgW - srcW));
  final clampedTop = math.min(srcTop, math.max(0.0, imgH - srcH));
  return Rect.fromLTWH(clampedLeft, clampedTop, srcW, srcH);
}

/// 将原图 [srcRect] 区域重采样并导出为标准 PNG 字节。
Future<Uint8List?> renderCroppedPngBytes({
  required ui.Image image,
  required Rect srcRect,
  required int outputWidth,
  int? outputHeight,
}) async {
  final outW = math.max(1, outputWidth);
  final safeAspect = srcRect.height <= 0 ? 1.0 : srcRect.width / srcRect.height;
  final outH = math.max(1, outputHeight ?? (outW / safeAspect).round());

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawImageRect(
    image,
    srcRect,
    Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    Paint()..filterQuality = FilterQuality.high,
  );
  final picture = recorder.endRecording();
  ui.Image? outImage;
  try {
    outImage = await picture.toImage(outW, outH);
    final byteData = await outImage.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    outImage?.dispose();
    picture.dispose();
  }
}

String _normalizePngFilename(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return 'cropped.png';
  final dot = cleaned.lastIndexOf('.');
  if (dot <= 0) return '$cleaned.png';
  return '${cleaned.substring(0, dot)}.png';
}

PageRoute<Uint8List> _buildCropperRoute(WidgetBuilder builder) {
  return PageRouteBuilder<Uint8List>(
    fullscreenDialog: true,
    transitionDuration: const Duration(milliseconds: 160),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}

/// 打开通用图片裁剪弹窗并直接返回裁剪后的 PNG 字节（取消或失败返回 `null`）。
Future<Uint8List?> showUniImageCropperModal(
  BuildContext context, {
  required Uint8List imageBytes,
  double? aspectRatio,
  UniCropShape cropShape = UniCropShape.rect,
  String title = '裁剪图片',
  int? outputWidth,
  int? outputHeight,
  int maxOutputDimension = 1080,
  bool showGrid = true,
  List<CropAspectOption>? aspectOptions,
}) {
  return Navigator.of(context).push<Uint8List>(
    _buildCropperRoute(
      (_) => UniImageCropperModal(
        imageBytes: imageBytes,
        aspectRatio: aspectRatio,
        cropShape: cropShape,
        title: title,
        outputWidth: outputWidth,
        outputHeight: outputHeight,
        maxOutputDimension: maxOutputDimension,
        showGrid: showGrid,
        aspectOptions: aspectOptions,
      ),
    ),
  );
}

/// 打开通用图片裁剪弹窗并返回包含 PNG 字节与规范文件名的 [CroppedImageResult]。
Future<CroppedImageResult?> showImageCropperModal(
  BuildContext context, {
  required Uint8List imageBytes,
  required String filename,
  double? aspectRatio,
  CropShape cropShape = CropShape.rect,
  String title = '裁剪图片',
  List<CropAspectOption>? aspectOptions,
  int maxOutputDimension = 1080,
}) async {
  ({int width, int height})? size;
  final bytes = await Navigator.of(context).push<Uint8List>(
    _buildCropperRoute(
      (_) => UniImageCropperModal(
        imageBytes: imageBytes,
        aspectRatio: aspectRatio,
        cropShape: cropShape,
        title: title,
        aspectOptions: aspectOptions,
        maxOutputDimension: maxOutputDimension,
        showGrid: cropShape != CropShape.round,
        onOutputSize: (w, h) => size = (width: w, height: h),
      ),
    ),
  );
  if (bytes == null) return null;
  return CroppedImageResult(
    bytes: bytes,
    filename: _normalizePngFilename(filename),
    width: size?.width ?? 0,
    height: size?.height ?? 0,
  );
}

/// 兼容别名。
typedef ImageCropperModal = UniImageCropperModal;

/// 全局通用图片裁剪工作台：支持单指拖动、双指缩放、PC 拖拽/滚轮缩放、
/// 圆形/矩形预览遮罩、预设比例切换，以及像素精确 PNG 导出。
class UniImageCropperModal extends StatefulWidget {
  final Uint8List imageBytes;
  final double? aspectRatio;
  final UniCropShape cropShape;
  final String title;
  final int? outputWidth;
  final int? outputHeight;
  final int maxOutputDimension;
  final bool showGrid;
  final List<CropAspectOption>? aspectOptions;
  final void Function(int width, int height)? onOutputSize;

  const UniImageCropperModal({
    super.key,
    required this.imageBytes,
    this.aspectRatio,
    this.cropShape = UniCropShape.rect,
    this.title = '裁剪图片',
    this.outputWidth,
    this.outputHeight,
    this.maxOutputDimension = 1080,
    this.showGrid = true,
    this.aspectOptions,
    this.onOutputSize,
  });

  @override
  State<UniImageCropperModal> createState() => _UniImageCropperModalState();
}

class _UniImageCropperModalState extends State<UniImageCropperModal> {
  ui.Image? _image;
  String? _loadError;
  bool _exporting = false;

  late double? _selectedAspect;
  double _scale = 1.0;
  Offset _panOffset = Offset.zero;

  double _startScale = 1.0;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    final options = widget.aspectOptions;
    if (options != null && options.isNotEmpty) {
      _selectedAspect = widget.aspectRatio ?? options.first.aspectRatio;
    } else {
      _selectedAspect = widget.aspectRatio;
    }
    _decodeImage();
  }

  @override
  void dispose() {
    _image?.dispose();
    _image = null;
    super.dispose();
  }

  Future<void> _decodeImage() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      try {
        final frame = await codec.getNextFrame();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        setState(() {
          _image?.dispose();
          _image = frame.image;
          _loadError = null;
        });
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadError = '无法读取该图片，请换一张常见格式的图片（JPG/PNG/WebP）。');
    }
  }

  double _effectiveAspect(ui.Image img) {
    if (widget.cropShape == UniCropShape.round) return 1.0;
    return _selectedAspect ?? (img.width / img.height);
  }

  Size _imageSize(ui.Image img) => Size(img.width.toDouble(), img.height.toDouble());

  void _resetTransform() {
    setState(() {
      _scale = 1.0;
      _panOffset = Offset.zero;
    });
  }

  void _selectAspect(double? aspect) {
    if (_selectedAspect == aspect) return;
    setState(() {
      _selectedAspect = aspect;
      _scale = 1.0;
      _panOffset = Offset.zero;
    });
  }

  void _onScaleStart(ScaleStartDetails details, Rect cropRect, Size imgSize) {
    final minScale = computeMinCropScale(imgSize, cropRect.size);
    final curScale = math.max(_scale, minScale);
    _startScale = curScale;
    _startOffset = clampCropOffset(
      offset: _panOffset,
      imageSize: imgSize,
      cropSize: cropRect.size,
      scale: curScale,
    );
    _startFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Rect cropRect, Size imgSize) {
    final minScale = computeMinCropScale(imgSize, cropRect.size);
    final maxScale = minScale * 5.0;
    final nextScale = (_startScale * details.scale).clamp(minScale, maxScale);
    final rel = (_startFocal - cropRect.center - _startOffset) / _startScale;
    final rawOffset = details.localFocalPoint - cropRect.center - rel * nextScale;
    setState(() {
      _scale = nextScale;
      _panOffset = clampCropOffset(
        offset: rawOffset,
        imageSize: imgSize,
        cropSize: cropRect.size,
        scale: nextScale,
      );
    });
  }

  void _onPointerSignal(PointerSignalEvent event, Rect cropRect, Size imgSize) {
    if (event is! PointerScrollEvent) return;
    final minScale = computeMinCropScale(imgSize, cropRect.size);
    final maxScale = minScale * 5.0;
    final curScale = math.max(_scale, minScale);
    final curOffset = clampCropOffset(
      offset: _panOffset,
      imageSize: imgSize,
      cropSize: cropRect.size,
      scale: curScale,
    );
    final factor = event.scrollDelta.dy > 0 ? 0.9 : 1.1;
    final nextScale = (curScale * factor).clamp(minScale, maxScale);
    final focal = event.localPosition;
    final rel = (focal - cropRect.center - curOffset) / curScale;
    final rawOffset = focal - cropRect.center - rel * nextScale;
    setState(() {
      _scale = nextScale;
      _panOffset = clampCropOffset(
        offset: rawOffset,
        imageSize: imgSize,
        cropSize: cropRect.size,
        scale: nextScale,
      );
    });
  }

  Future<void> _confirmCrop() async {
    final img = _image;
    if (img == null || _exporting || _viewportSize.isEmpty) return;

    setState(() => _exporting = true);
    try {
      final imgSize = _imageSize(img);
      final cropRect = computeCropViewportRect(_viewportSize, _effectiveAspect(img));
      final minScale = computeMinCropScale(imgSize, cropRect.size);
      final scale = math.max(_scale, minScale);
      final offset = clampCropOffset(
        offset: _panOffset,
        imageSize: imgSize,
        cropSize: cropRect.size,
        scale: scale,
      );
      final srcRect = computeCropSourceRect(
        imageSize: imgSize,
        cropRect: cropRect,
        scale: scale,
        offset: offset,
      );

      final int outW;
      final int outH;
      if (widget.outputWidth != null) {
        outW = math.max(1, widget.outputWidth!);
        final safeAspect = srcRect.height <= 0 ? 1.0 : srcRect.width / srcRect.height;
        outH = math.max(1, widget.outputHeight ?? (outW / safeAspect).round());
      } else {
        final maxSide = math.max(srcRect.width, srcRect.height);
        final outFactor = maxSide > widget.maxOutputDimension
            ? widget.maxOutputDimension / maxSide
            : 1.0;
        outW = math.max(1, (srcRect.width * outFactor).round());
        outH = math.max(1, (srcRect.height * outFactor).round());
      }

      final pngBytes = await renderCroppedPngBytes(
        image: img,
        srcRect: srcRect,
        outputWidth: outW,
        outputHeight: outH,
      );
      if (pngBytes == null) {
        throw StateError('empty png bytes');
      }
      widget.onOutputSize?.call(outW, outH);
      if (!mounted) return;
      Navigator.of(context).pop(pngBytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _exporting = false);
      showUniToast(context, '裁剪导出失败，请重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaPadding = MediaQuery.paddingOf(context);
    const bg = Color(0xFF0B111E);
    const fg = Color(0xFFF7F1E4);
    const muted = Color(0xFFA6B1C7);
    final options = widget.aspectOptions;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: bg,
        body: Column(
          children: [
            SizedBox(height: mediaPadding.top > 0 ? mediaPadding.top + 6.0 : 12.0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 60,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _exporting ? null : () => Navigator.of(context).pop(null),
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0x28FFFFFF)),
                          ),
                          child: const AppIcon('x-outline', size: 20, color: fg),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uiSans(size: 16, weight: FontWeight.w700, color: fg, height: 1.4),
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: (_image == null || _exporting) ? null : _resetTransform,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          '重置',
                          style: uiSans(
                            size: 13,
                            weight: FontWeight.w600,
                            color: _image == null ? muted : fg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildCropArea(muted),
            ),
            if (options != null &&
                options.isNotEmpty &&
                widget.cropShape != UniCropShape.round)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final opt in options)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _AspectChip(
                            label: opt.label,
                            active: _selectedAspect == opt.aspectRatio,
                            onTap: _exporting ? null : () => _selectAspect(opt.aspectRatio),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Text(
                '拖动调整位置 · 双指或滚轮缩放',
                style: uiSans(size: 12, color: muted, height: 1.4),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                mediaPadding.bottom > 0 ? mediaPadding.bottom + 10.0 : 18.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _exporting ? null : () => Navigator.of(context).pop(null),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: fg,
                          side: const BorderSide(color: Color(0x4DFFFFFF)),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          '取消',
                          style: uiSans(size: 14, weight: FontWeight.w700, color: fg),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: (_image == null || _exporting) ? null : _confirmCrop,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: UniColors.light.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFF334155),
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: _exporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                '确认使用',
                                style: uiSans(size: 14, weight: FontWeight.w700, color: Colors.white),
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
    );
  }

  Widget _buildCropArea(Color muted) {
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            _loadError!,
            textAlign: TextAlign.center,
            style: uiSans(size: 14, color: muted, height: 1.6),
          ),
        ),
      );
    }
    final img = _image;
    if (img == null) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFFF7F1E4)),
      );
    }

    final imgSize = _imageSize(img);
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _viewportSize = viewport;
        final cropRect = computeCropViewportRect(viewport, _effectiveAspect(img));
        final minScale = computeMinCropScale(imgSize, cropRect.size);
        final effectiveScale = math.max(_scale, minScale);
        final effectiveOffset = clampCropOffset(
          offset: _panOffset,
          imageSize: imgSize,
          cropSize: cropRect.size,
          scale: effectiveScale,
        );
        if (_scale < minScale) {
          _scale = minScale;
          _panOffset = effectiveOffset;
        }

        return Listener(
          onPointerSignal: (e) => _onPointerSignal(e, cropRect, imgSize),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (d) => _onScaleStart(d, cropRect, imgSize),
            onScaleUpdate: (d) => _onScaleUpdate(d, cropRect, imgSize),
            child: ClipRect(
              child: CustomPaint(
                size: viewport,
                painter: _CropCanvasPainter(
                  image: img,
                  cropRect: cropRect,
                  scale: effectiveScale,
                  panOffset: effectiveOffset,
                  shape: widget.cropShape,
                  showGrid: widget.showGrid,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AspectChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const _AspectChip({required this.label, required this.active, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFFFFD34E) : const Color(0x26FFFFFF),
      shape: StadiumBorder(
        side: BorderSide(
          color: active ? const Color(0xFFFFD34E) : const Color(0x38FFFFFF),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: uiSans(
              size: 13,
              weight: FontWeight.w700,
              color: active ? const Color(0xFF17223B) : const Color(0xFFF7F1E4),
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _CropCanvasPainter extends CustomPainter {
  final ui.Image image;
  final Rect cropRect;
  final double scale;
  final Offset panOffset;
  final UniCropShape shape;
  final bool showGrid;

  const _CropCanvasPainter({
    required this.image,
    required this.cropRect,
    required this.scale,
    required this.panOffset,
    required this.shape,
    required this.showGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final drawW = image.width * scale;
    final drawH = image.height * scale;
    final dstRect = Rect.fromCenter(
      center: cropRect.center + panOffset,
      width: drawW,
      height: drawH,
    );
    final srcRect = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.medium,
    );

    final overlay = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (shape == UniCropShape.round) {
      overlay.addOval(cropRect);
    } else {
      overlay.addRRect(RRect.fromRectAndRadius(cropRect, const Radius.circular(8)));
    }
    canvas.drawPath(
      overlay,
      Paint()..color = const Color(0xB30B111E),
    );

    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    if (shape == UniCropShape.round) {
      // 头像圆形预览保持干净，不画网格辅助线
      canvas.drawOval(cropRect, borderPaint);
      return;
    }

    canvas.drawRRect(RRect.fromRectAndRadius(cropRect, const Radius.circular(8)), borderPaint);

    if (showGrid) {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      for (var i = 1; i <= 2; i++) {
        final dx = cropRect.left + cropRect.width * i / 3;
        final dy = cropRect.top + cropRect.height * i / 3;
        canvas.drawLine(Offset(dx, cropRect.top), Offset(dx, cropRect.bottom), gridPaint);
        canvas.drawLine(Offset(cropRect.left, dy), Offset(cropRect.right, dy), gridPaint);
      }
    }

    final cornerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    const corner = 18.0;
    final l = cropRect.left;
    final r = cropRect.right;
    final t = cropRect.top;
    final b = cropRect.bottom;
    canvas.drawLine(Offset(l, t + corner), Offset(l, t), cornerPaint);
    canvas.drawLine(Offset(l, t), Offset(l + corner, t), cornerPaint);
    canvas.drawLine(Offset(r - corner, t), Offset(r, t), cornerPaint);
    canvas.drawLine(Offset(r, t), Offset(r, t + corner), cornerPaint);
    canvas.drawLine(Offset(l, b - corner), Offset(l, b), cornerPaint);
    canvas.drawLine(Offset(l, b), Offset(l + corner, b), cornerPaint);
    canvas.drawLine(Offset(r - corner, b), Offset(r, b), cornerPaint);
    canvas.drawLine(Offset(r, b), Offset(r, b - corner), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _CropCanvasPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.cropRect != cropRect ||
      oldDelegate.scale != scale ||
      oldDelegate.panOffset != panOffset ||
      oldDelegate.shape != shape ||
      oldDelegate.showGrid != showGrid;
}
