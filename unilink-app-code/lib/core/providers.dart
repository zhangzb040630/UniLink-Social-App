import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'navigation/app_navigator.dart';
import 'network/api_client.dart';
import 'storage/token_storage.dart';
import 'ws/ws_client.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return AppTokenStorage();
});

final wsClientProvider = Provider<WsClient>((ref) {
  final client = WsClient();
  ref.onDispose(client.dispose);
  return client;
});

final unauthorizedHandlerProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    ref.read(wsClientProvider).disconnect();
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
