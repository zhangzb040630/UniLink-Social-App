import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/admin_api.dart';
import '../api/admin_api_exception.dart';
import '../models/admin_models.dart';

final GlobalKey<NavigatorState> adminNavigatorKey = GlobalKey<NavigatorState>();

class AdminStore extends ChangeNotifier {
  static const _tokenKey = 'unilink_admin_token';

  late final AdminApi api = AdminApi(
    tokenProvider: () => _token,
    onUnauthorized: handleUnauthorized,
  );

  String? _token;
  AdminMe? _currentAdmin;
  AdminOverview? _overview;
  bool _initialized = false;
  bool _redirectingToLogin = false;

  String? get token => _token;
  AdminMe? get currentAdmin => _currentAdmin;
  AdminOverview? get overview => _overview;
  int get pendingReportCount => _overview?.pendingReportCount ?? 0;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty && (_currentAdmin?.isAdmin ?? false);
  bool get initialized => _initialized;

  Future<void> _saveToken(String? value) async {
    _token = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(_tokenKey);
      } else {
        await prefs.setString(_tokenKey, value);
      }
    } catch (_) {
      // 测试环境未初始化 prefs 插件时忽略持久化异常。
    }
  }

  Future<String?> _readToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<bool> initSession() async {
    if (_initialized) return isLoggedIn;
    final stored = await _readToken();
    if (stored == null || stored.isEmpty) {
      _initialized = true;
      notifyListeners();
      return false;
    }
    _token = stored;
    try {
      final me = await api.me(notifyUnauthorized: false);
      if (!me.isAdmin) {
        await _saveToken(null);
        _currentAdmin = null;
        _overview = null;
        _initialized = true;
        notifyListeners();
        return false;
      }
      _currentAdmin = me;
      _initialized = true;
      await refreshOverview();
      notifyListeners();
      return true;
    } catch (_) {
      await _saveToken(null);
      _currentAdmin = null;
      _overview = null;
      _initialized = true;
      notifyListeners();
      return false;
    }
  }

  Future<void> login(String username, String password) async {
    final (token, user) = await api.login(username.trim(), password);
    await _saveToken(token);
    if (!user.isAdmin) {
      try {
        await api.logout();
      } catch (_) {}
      await _saveToken(null);
      _currentAdmin = null;
      _overview = null;
      notifyListeners();
      throw const AdminApiException(40300, '该账号不是平台管理员，无法进入管理后台', statusCode: 403);
    }
    _currentAdmin = user;
    _initialized = true;
    _redirectingToLogin = false;
    try {
      _overview = await api.getOverview();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> logout() async {
    if (_token != null && _token!.isNotEmpty) {
      try {
        await api.logout();
      } catch (_) {}
    }
    await _saveToken(null);
    _currentAdmin = null;
    _overview = null;
    _redirectingToLogin = false;
    notifyListeners();
  }

  Future<AdminOverview> refreshOverview() async {
    final data = await api.getOverview();
    _overview = data;
    notifyListeners();
    return data;
  }

  void handleUnauthorized() {
    _token = null;
    _currentAdmin = null;
    _overview = null;
    _saveToken(null);
    notifyListeners();
    if (_redirectingToLogin) return;
    _redirectingToLogin = true;
    final nav = adminNavigatorKey.currentState;
    if (nav != null) {
      nav.pushNamedAndRemoveUntil('/login', (_) => false);
    }
    Future.microtask(() => _redirectingToLogin = false);
  }
}

final AdminStore adminStore = AdminStore();
