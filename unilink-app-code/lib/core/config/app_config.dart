class AppConfig {
  AppConfig._();

  /// 默认指向本机后端；Android 模拟器请使用：
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:8080`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static String get normalizedBaseUrl => apiBaseUrl.endsWith('/')
      ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
      : apiBaseUrl;

  static String wsUrl(String token) {
    final uri = Uri.parse(normalizedBaseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final wsUri = uri.replace(
      scheme: scheme,
      path: '${uri.path}/ws',
      queryParameters: {'token': token},
    );
    return wsUri.toString();
  }

  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final rel = path.startsWith('/') ? path : '/$path';
    return '$normalizedBaseUrl$rel';
  }
}
