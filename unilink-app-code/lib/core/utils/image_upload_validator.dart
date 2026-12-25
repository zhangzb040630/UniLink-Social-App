import 'dart:typed_data';

/// 单张图片最大允许体积：10 MB（与后端 LocalFileStorageService 保持一致）。
const int kMaxPickedImageBytes = 10 * 1024 * 1024;

/// 校验选中图片字节是否非空、未超限且匹配常见图片魔数（JPG/PNG/WebP/GIF）。
/// 校验通过返回 `null`，否则返回可直接展示给用户的中文错误提示。
String? validatePickedImageBytes(Uint8List bytes) {
  if (bytes.isEmpty) {
    return '读取图片失败，请重新选择。';
  }
  if (bytes.length > kMaxPickedImageBytes) {
    return '图片不能超过 10MB，请换一张再试。';
  }
  final isPng = bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A;
  final isJpeg = bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF;
  final isGif = bytes.length >= 6 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x38 &&
      (bytes[4] == 0x37 || bytes[4] == 0x39) &&
      bytes[5] == 0x61;
  final isWebp = bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50;
  if (!isPng && !isJpeg && !isGif && !isWebp) {
    return '仅支持 JPG、PNG、WebP 格式的图片。';
  }
  return null;
}
