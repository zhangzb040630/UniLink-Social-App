import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/providers.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../models/auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final sessionProvider = NotifierProvider<SessionController, AuthState>(SessionController.new);

class SessionController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  @override
  AuthState build() => const AuthState.unknown();

  Future<AuthState> bootstrap() async {
    final token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState.unauthenticated();
      return state;
    }
    try {
      final user = await _repo.me(notifyUnauthorized: false);
      state = user.onboardingDone
          ? AuthState.authenticated(user)
          : AuthState.needsOnboarding(user);
      return state;
    } catch (_) {
      await _storage.clearToken();
      state = const AuthState.unauthenticated();
      return state;
    }
  }

  Future<MeUser> login({
    required String username,
    required String password,
  }) async {
    final res = await _repo.login(username: username, password: password);
    await _storage.writeToken(res.token);
    state = res.user.onboardingDone
        ? AuthState.authenticated(res.user)
        : AuthState.needsOnboarding(res.user);
    return res.user;
  }

  Future<MeUser> register({
    required String username,
    required String password,
    required String phone,
    String? email,
  }) async {
    final res = await _repo.register(
      username: username,
      password: password,
      phone: phone,
      email: email,
    );
    await _storage.writeToken(res.token);
    state = AuthState.needsOnboarding(res.user);
    return res.user;
  }

  Future<MeUser> completeOnboarding({
    required List<int> tagIds,
    required List<String> customTags,
    required String currentStatus,
  }) async {
    final user = await _repo.completeOnboarding(
      tagIds: tagIds,
      customTags: customTags,
      currentStatus: currentStatus,
    );
    state = AuthState.authenticated(user);
    return user;
  }

  Future<MeUser?> refreshMe() async {
    try {
      final user = await _repo.me();
      state = user.onboardingDone
          ? AuthState.authenticated(user)
          : AuthState.needsOnboarding(user);
      return user;
    } catch (_) {
      return null;
    }
  }

  void setUser(MeUser user) {
    state = user.onboardingDone
        ? AuthState.authenticated(user)
        : AuthState.needsOnboarding(user);
  }

  Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (_) {
      // 忽略网络/过期错误，始终清除本地会话。
    }
    await _storage.clearToken();
    state = const AuthState.unauthenticated();
  }

  Future<void> forceSignOut() async {
    await _storage.clearToken();
    state = const AuthState.unauthenticated();
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
  }
}
