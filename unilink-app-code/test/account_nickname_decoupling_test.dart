import 'package:design_app/core/network/page_result.dart';
import 'package:design_app/core/providers.dart';
import 'package:design_app/core/storage/token_storage.dart';
import 'package:design_app/features/auth/data/auth_repository.dart';
import 'package:design_app/features/auth/models/auth_models.dart';
import 'package:design_app/features/auth/providers/session_provider.dart';
import 'package:design_app/features/chat/providers/realtime_providers.dart';
import 'package:design_app/features/friend/data/friend_repository.dart';
import 'package:design_app/features/friend/models/friend_models.dart';
import 'package:design_app/features/friend/providers/friend_providers.dart';
import 'package:design_app/features/post/data/post_repository.dart';
import 'package:design_app/features/post/models/post_models.dart';
import 'package:design_app/features/post/providers/post_providers.dart';
import 'package:design_app/features/team/data/team_repository.dart';
import 'package:design_app/features/team/models/team_models.dart';
import 'package:design_app/features/team/providers/team_providers.dart';
import 'package:design_app/features/user/models/user_models.dart';
import 'package:design_app/screens/login_screen.dart';
import 'package:design_app/screens/me_screen.dart';
import 'package:design_app/screens/register_screen.dart';
import 'package:design_app/screens/settings_screen.dart';
import 'package:design_app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SeededSession extends SessionController {
  final MeUser _user;
  _SeededSession(this._user);

  @override
  AuthState build() => AuthState.authenticated(_user);

  @override
  Future<MeUser?> refreshMe() async => _user;
}

class _StubAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyFriendRepo implements FriendRepository {
  @override
  Future<List<UserCardModel>> listFriends() async => const [];

  @override
  Future<PageResult<FriendRequestModel>> listRequests({
    required String type,
    int page = 1,
    int pageSize = 20,
  }) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyPostRepo implements PostRepository {
  @override
  Future<PageResult<PostCardModel>> listMyPosts({int page = 1, int pageSize = 20}) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  Future<PageResult<PostCardModel>> listLikedPosts({int page = 1, int pageSize = 20}) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  Future<PageResult<PostCardModel>> listFavoritedPosts({int page = 1, int pageSize = 20}) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyTeamRepo implements TeamRepository {
  @override
  Future<PageResult<TeamCardModel>> listMyTeams({
    String role = 'created',
    int page = 1,
    int pageSize = 20,
  }) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  Future<PageResult<TeamCardModel>> listLikedTeams({int page = 1, int pageSize = 20}) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  Future<PageResult<TeamCardModel>> listFavoritedTeams({int page = 1, int pageSize = 20}) async =>
      PageResult(list: const [], total: 0, page: page, pageSize: pageSize);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyInbox extends InboxController {
  @override
  InboxState build() => const InboxState(
        conversationsLoaded: true,
        notificationsLoaded: true,
      );

  @override
  Future<void> refreshAll({bool silent = false}) async {}
}

const _sampleUser = MeUser(
  id: 7,
  username: 'login_acc_007',
  phone: '13800000007',
  role: 'USER',
  onboardingDone: true,
  profile: UserProfileModel(
    userId: 7,
    nickname: '元气小橘82',
    gender: 'UNKNOWN',
    school: '日光大学',
  ),
);

void main() {
  testWidgets('LoginScreen uses 账号 copy and validates empty account', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('账号'), findsOneWidget);
    expect(find.text('输入你的账号'), findsOneWidget);
    expect(find.textContaining('用户名'), findsNothing);

    await tester.tap(find.text('进广场看看'));
    await tester.pump();
    expect(find.text('请输入账号。'), findsOneWidget);
  });

  testWidgets('RegisterScreen uses 账号 copy and validates format', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('账号'), findsOneWidget);
    expect(find.text('3–20 位字母、数字或下划线'), findsOneWidget);
    expect(find.textContaining('用户名'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'a!');
    final submitBtn = find.text('注册并继续');
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('账号需要 3–20 位字母、数字或下划线。'), findsOneWidget);
  });

  testWidgets('SettingsScreen labels login account as 登录账号', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_sampleUser)),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('登录账号'), findsOneWidget);
    expect(find.text('login_acc_007'), findsOneWidget);
    expect(find.text('用户名'), findsNothing);
  });

  testWidgets('MeScreen displays nickname and hides login username in header', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_sampleUser)),
          friendRepositoryProvider.overrideWithValue(_EmptyFriendRepo()),
          postRepositoryProvider.overrideWithValue(_EmptyPostRepo()),
          teamRepositoryProvider.overrideWithValue(_EmptyTeamRepo()),
          inboxProvider.overrideWith(_EmptyInbox.new),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const MeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('元气小橘82'), findsOneWidget);
    expect(find.textContaining('日光大学'), findsWidgets);
    expect(find.textContaining('LOGIN_ACC_007'), findsNothing);
    expect(find.textContaining('login_acc_007'), findsNothing);
  });
}
