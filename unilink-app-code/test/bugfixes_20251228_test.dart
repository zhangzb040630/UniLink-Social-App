import 'package:design_app/core/navigation/route_args.dart';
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
import 'package:design_app/features/post/models/post_models.dart';
import 'package:design_app/features/user/data/user_repository.dart';
import 'package:design_app/features/user/models/user_models.dart';
import 'package:design_app/features/user/providers/user_providers.dart';
import 'package:design_app/screens/login_screen.dart';
import 'package:design_app/screens/messages_screen.dart';
import 'package:design_app/screens/plaza_screen.dart';
import 'package:design_app/screens/profile_screen.dart';
import 'package:design_app/screens/recommend_screen.dart';
import 'package:design_app/screens/search_screen.dart';
import 'package:design_app/screens/tag_users_screen.dart';
import 'package:design_app/theme.dart';
import 'package:design_app/widgets/common.dart';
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

class _EmptyInbox extends InboxController {
  @override
  InboxState build() => const InboxState(
        conversationsLoaded: true,
        notificationsLoaded: true,
      );

  @override
  Future<void> refreshAll({bool silent = false}) async {}
}

class _StubAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserRepo implements UserRepository {
  final String relation;
  final List<UserCardModel> plazaPeople;
  final List<SearchUserItemModel> searchUserItems;
  final List<RecommendItemModel> recommendItems;

  _FakeUserRepo({
    this.relation = 'NONE',
    this.plazaPeople = const [],
    this.searchUserItems = const [],
    this.recommendItems = const [],
  });

  @override
  Future<UserHomeModel> getUserHome(int userId, {int page = 1}) async {
    return UserHomeModel(
      profile: UserCardModel(
        id: userId,
        nickname: '测试用户$userId',
        gender: 'MALE',
        age: 22,
        city: '杭州',
        school: '浙江大学',
      ),
      relation: relation,
      posts: const PageResult<PostCardModel>(list: [], total: 0, page: 1, pageSize: 20),
    );
  }

  @override
  Future<PageResult<UserCardModel>> searchPlaza({
    List<int>? tagIds,
    String? gender,
    int? ageMin,
    int? ageMax,
    String? city,
    String? keyword,
    int page = 1,
    int pageSize = 20,
  }) async {
    return PageResult<UserCardModel>(
      list: plazaPeople,
      total: plazaPeople.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<PageResult<UserCardModel>> listUsersByTag(
    int tagId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    return PageResult<UserCardModel>(
      list: plazaPeople,
      total: plazaPeople.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<RecommendResponseModel> getRecommendations({bool refresh = false}) async {
    return RecommendResponseModel(
      list: recommendItems,
      needMoreTags: false,
    );
  }

  @override
  Future<PageResult<SearchUserItemModel>> searchUsers(
    String keyword, {
    int page = 1,
    int pageSize = 20,
  }) async {
    return PageResult<SearchUserItemModel>(
      list: searchUserItems,
      total: searchUserItems.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFriendRepo implements FriendRepository {
  final List<UserCardModel> friends;
  final List<FriendRequestModel> sentRequests;

  _FakeFriendRepo({
    this.friends = const [],
    this.sentRequests = const [],
  });

  @override
  Future<List<UserCardModel>> listFriends() async => friends;

  @override
  Future<PageResult<FriendRequestModel>> listRequests({
    required String type,
    int page = 1,
    int pageSize = 50,
  }) async {
    final list = type == 'sent' ? sentRequests : const <FriendRequestModel>[];
    return PageResult<FriendRequestModel>(
      list: list,
      total: list.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _meUser = MeUser(
  id: 100,
  username: 'me_user',
  phone: '13800000100',
  role: 'USER',
  onboardingDone: true,
  profile: UserProfileModel(userId: 100, nickname: '我自己', gender: 'MALE'),
);

void main() {
  testWidgets('1. Delete friend option in ProfileScreen more sheet shows person_remove_outlined icon',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          userRepositoryProvider.overrideWithValue(_FakeUserRepo(relation: 'FRIEND')),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/profile', arguments: ProfileArgs(200)),
            builder: (_) => const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dotsBtn = find.byWidgetPredicate((w) => w is AppIcon && w.name == 'dots-outline');
    expect(dotsBtn, findsOneWidget);
    await tester.tap(dotsBtn);
    await tester.pumpAndSettle();

    expect(find.text('删除好友'), findsOneWidget);
    expect(find.byIcon(Icons.person_remove_outlined), findsOneWidget);
  });

  testWidgets('2. PlazaScreen cards show green-check / pending-clock / add-friend icons by relation',
      (tester) async {
    const friendCard = UserCardModel(id: 11, nickname: '好友甲', city: '杭州');
    const pendingCard = UserCardModel(id: 12, nickname: '待通过乙', city: '杭州');
    const strangerCard = UserCardModel(id: 13, nickname: '陌生人丙', city: '杭州');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          inboxProvider.overrideWith(_EmptyInbox.new),
          userRepositoryProvider.overrideWithValue(
            _FakeUserRepo(plazaPeople: const [friendCard, pendingCard, strangerCard]),
          ),
          friendRepositoryProvider.overrideWithValue(
            _FakeFriendRepo(
              friends: const [friendCard],
              sentRequests: const [
                FriendRequestModel(
                  id: 1,
                  user: pendingCard,
                  fromUserId: 100,
                  toUserId: 12,
                  status: 'PENDING',
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(
            width: 390,
            height: 900,
            child: PlazaScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('已添加'), findsNothing);
    expect(find.text('已申请'), findsNothing);
    expect(find.text('已是好友'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is FriendStatusIconButton && w.status == FriendActionStatus.friend,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is FriendStatusIconButton && w.status == FriendActionStatus.pending,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((w) => w is IconCircleButton && w.icon == 'user-plus-outline'),
      findsOneWidget,
    );
  });

  testWidgets('3 & 7. ProfileScreen detects self by targetUserId == currentUserId even when relation is NONE',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          // 真实后端查看自己主页时 relation 返回 NONE
          userRepositoryProvider.overrideWithValue(_FakeUserRepo(relation: 'NONE')),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/profile', arguments: ProfileArgs(100)),
            builder: (_) => const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('我的主页'), findsOneWidget);
    expect(find.text('更换背景'), findsOneWidget);
    expect(find.text('编辑资料'), findsOneWidget);
    expect(find.text('加个好友'), findsNothing);
    expect(find.text('先私聊'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'dots-outline'), findsNothing);
  });

  testWidgets('4. LoginScreen welcome card does not overflow under larger text scale', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.3),
            ),
            child: LoginScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('把想做的事说出来'), findsOneWidget);
  });

  testWidgets('5. showFriendRequestSheet submits and pops without _dependents.isEmpty crash',
      (tester) async {
    var submittedText = '';
    var onSentCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  showFriendRequestSheet(
                    ctx,
                    '林小溪',
                    onSent: () => onSentCalled = true,
                    onSubmit: (msg) async {
                      submittedText = msg;
                      showUniToast(ctx, '好友申请已发给林小溪。');
                      return true;
                    },
                  );
                },
                child: const Text('open-sheet'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();

    expect(find.text('写一句想认识的理由，不写也可以。'), findsNothing);
    expect(find.textContaining('最多 100 字'), findsNothing);

    await tester.enterText(find.byType(TextField), '你好呀，交个朋友');
    await tester.pump();
    await tester.tap(find.text('发送申请'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(submittedText, '你好呀，交个朋友');
    expect(onSentCalled, isTrue);
    expect(find.text('发送申请'), findsNothing);
  });

  testWidgets('6. Redundant prompts removed from MessagesScreen and PlazaScreen add sheet/footer',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          inboxProvider.overrideWith(_EmptyInbox.new),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(width: 390, height: 844, child: MessagesScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('慢慢回，不着急。'), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          inboxProvider.overrideWith(_EmptyInbox.new),
          userRepositoryProvider.overrideWithValue(
            _FakeUserRepo(plazaPeople: const [UserCardModel(id: 21, nickname: '路人甲')]),
          ),
          friendRepositoryProvider.overrideWithValue(_FakeFriendRepo()),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(width: 390, height: 844, child: PlazaScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('广场慢慢逛，已经到底啦。'), findsOneWidget);
    expect(find.textContaining('（共'), findsNothing);

    await tester.tap(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'plus-outline'));
    await tester.pumpAndSettle();
    expect(find.text('发一条动态，或者发起一个小局。'), findsNothing);
    expect(find.text('说说此刻，配张图'), findsNothing);
    expect(find.text('约一件想做的事'), findsNothing);
    expect(find.text('发帖子'), findsOneWidget);
    expect(find.text('创建队伍'), findsOneWidget);
  });

  testWidgets('7. TagUsers, Recommend, Search, and Profile use icon-only friend status buttons',
      (tester) async {
    const friendCard = UserCardModel(id: 31, nickname: '好友A', city: '杭州');
    const pendingCard = UserCardModel(id: 32, nickname: '待通过B', city: '杭州');
    const strangerCard = UserCardModel(id: 33, nickname: '陌生人C', city: '杭州');
    final fakeFriends = _FakeFriendRepo(
      friends: const [friendCard],
      sentRequests: const [
        FriendRequestModel(
          id: 9,
          user: pendingCard,
          fromUserId: 100,
          toUserId: 32,
          status: 'PENDING',
        ),
      ],
    );

    // TagUsersScreen
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          userRepositoryProvider.overrideWithValue(
            _FakeUserRepo(plazaPeople: const [friendCard, pendingCard, strangerCard]),
          ),
          friendRepositoryProvider.overrideWithValue(fakeFriends),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(
              name: '/tag-users',
              arguments: TagUsersArgs(tagId: 1, tagName: '摄影'),
            ),
            builder: (_) => const TagUsersScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.friend), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.pending), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is IconCircleButton && w.icon == 'user-plus-outline'), findsOneWidget);

    // RecommendScreen
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          inboxProvider.overrideWith(_EmptyInbox.new),
          userRepositoryProvider.overrideWithValue(
            _FakeUserRepo(
              recommendItems: const [
                RecommendItemModel(user: friendCard, score: 90, reasons: ['同城']),
                RecommendItemModel(user: pendingCard, score: 80, reasons: ['同频']),
                RecommendItemModel(user: strangerCard, score: 70, reasons: ['兴趣相近']),
              ],
            ),
          ),
          friendRepositoryProvider.overrideWithValue(fakeFriends),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(width: 390, height: 1200, child: RecommendScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已发送申请'), findsNothing);
    expect(find.text('已是好友'), findsNothing);
    expect(find.text('加个好友'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.friend), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.pending), findsOneWidget);

    // SearchScreen
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          userRepositoryProvider.overrideWithValue(
            _FakeUserRepo(
              searchUserItems: const [
                SearchUserItemModel(user: friendCard, relation: 'FRIEND'),
                SearchUserItemModel(user: pendingCard, relation: 'PENDING_OUT'),
                SearchUserItemModel(user: strangerCard, relation: 'NONE'),
              ],
            ),
          ),
          friendRepositoryProvider.overrideWithValue(fakeFriends),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(width: 390, height: 1200, child: SearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '好友');
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('已是好友'), findsNothing);
    expect(find.text('申请中'), findsNothing);
    expect(find.text('加个好友'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.friend), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.pending), findsOneWidget);

    // ProfileScreen PENDING_OUT
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
          sessionProvider.overrideWith(() => _SeededSession(_meUser)),
          userRepositoryProvider.overrideWithValue(_FakeUserRepo(relation: 'PENDING_OUT')),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/profile', arguments: ProfileArgs(32)),
            builder: (_) => const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('申请中'), findsNothing);
    expect(find.byWidgetPredicate((w) => w is FriendStatusIconButton && w.status == FriendActionStatus.pending), findsOneWidget);
    expect(find.text('先私聊'), findsOneWidget);
  });

  testWidgets('8. FriendStatusIconButton renders green check for friend and clock for pending',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: const Scaffold(
          body: Row(
            children: [
              FriendStatusIconButton(status: FriendActionStatus.friend),
              FriendStatusIconButton(status: FriendActionStatus.pending),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final checkIcon = tester.widget<AppIcon>(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == 'check-outline'),
    );
    expect(checkIcon.color, UniColors.light.sageInk);

    final clockIcon = tester.widget<AppIcon>(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == 'clock-outline'),
    );
    expect(clockIcon.color, UniColors.light.sunSoftInk);
  });
}
