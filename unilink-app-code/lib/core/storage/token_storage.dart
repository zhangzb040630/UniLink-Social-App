import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clearToken();
}

class AppTokenStorage implements TokenStorage {
  static const String _key = 'unilink_app_token';
  final FlutterSecureStorage _secure;

  AppTokenStorage({FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ?? const FlutterSecureStorage();

  @override
  Future<String?> readToken() async {
    if (!kIsWeb) {
      try {
        final v = await _secure.read(key: _key);
        if (v != null && v.isNotEmpty) return v;
      } catch (_) {
        // 平台不支持或未解锁密钥环时回退 SharedPreferences
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString(_key);
      return (v != null && v.isNotEmpty) ? v : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeToken(String token) async {
    if (!kIsWeb) {
      try {
        await _secure.write(key: _key, value: token);
        return;
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, token);
    } catch (_) {}
  }

  @override
  Future<void> clearToken() async {
    if (!kIsWeb) {
      try {
        await _secure.delete(key: _key);
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}

class MemoryTokenStorage implements TokenStorage {
  String? _token;
  MemoryTokenStorage([this._token]);

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> clearToken() async => _token = null;
}
