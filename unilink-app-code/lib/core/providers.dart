import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'navigation/app_navigator.dart';
import 'network/api_client.dart';
import 'storage/token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return AppTokenStorage();
});

final unauthorizedHandlerProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
  };
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  final onUnauthorized = ref.watch(unauthorizedHandlerProvider);
  return ApiClient(
    tokenStorage: storage,
    onUnauthorized: onUnauthorized,
  );
});
