class AdminConfig {
  AdminConfig._();

  /// 通过 `--dart-define=API_BASE_URL=http://...` 覆盖。
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    final rel = path.startsWith('/') ? path : '/$path';
    return '$base$rel';
  }
}
