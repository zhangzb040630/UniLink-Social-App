import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_state.dart';
import 'core/navigation/app_navigator.dart';
import 'features/chat/providers/realtime_providers.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/onboarding_flow_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/plaza_screen.dart';
import 'screens/recommend_screen.dart';
import 'screens/teams_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/me_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/team_detail_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/group_chat_screen.dart';
import 'screens/publish_screen.dart';
import 'screens/post_detail_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/search_screen.dart';
import 'screens/create_team_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/my_posts_screen.dart';
import 'screens/my_likes_screen.dart';
import 'screens/my_favorites_screen.dart';
import 'screens/friends_screen.dart';
import 'screens/friend_requests_screen.dart';
import 'screens/blacklist_screen.dart';
import 'screens/report_screen.dart';
import 'screens/change_password_screen.dart';
import 'screens/my_teams_screen.dart';
import 'screens/team_approvals_screen.dart';
import 'screens/friend_picker_screen.dart';
import 'screens/tag_users_screen.dart';
import 'screens/image_viewer_screen.dart';
import 'screens/join_answer_screen.dart';
import 'screens/join_password_screen.dart';
import 'screens/edit_team_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: UniLinkApp()));
}

class UniLinkApp extends ConsumerWidget {
  const UniLinkApp({super.key});

  static final Map<String, WidgetBuilder> _routes = {
    '/': (_) => const SplashScreen(),
    '/splash': (_) => const SplashScreen(),
    '/login': (_) => const LoginScreen(),
    '/register': (_) => const RegisterScreen(),
    '/onboarding-flow': (_) => const OnboardingFlowScreen(),
    '/onboarding': (_) => const OnboardingScreen(),
    '/plaza': (_) => const PlazaScreen(),
    '/recommend': (_) => const RecommendScreen(),
    '/teams': (_) => const TeamsScreen(),
    '/messages': (_) => const MessagesScreen(),
    '/me': (_) => const MeScreen(),
    '/profile': (_) => const ProfileScreen(),
    '/team-detail': (_) => const TeamDetailScreen(),
    '/chat': (_) => const ChatScreen(),
    '/group-chat': (_) => const GroupChatScreen(),
    '/publish': (_) => const PublishScreen(),
    '/post-detail': (_) => const PostDetailScreen(),
    '/settings': (_) => const SettingsScreen(),
    '/search': (_) => const SearchScreen(),
    '/create-team': (_) => const CreateTeamScreen(),
    '/edit-profile': (_) => const EditProfileScreen(),
    '/my-posts': (_) => const MyPostsScreen(),
    '/my-likes': (_) => const MyLikesScreen(),
    '/my-favorites': (_) => const MyFavoritesScreen(),
    '/friends': (_) => const FriendsScreen(),
    '/friend-requests': (_) => const FriendRequestsScreen(),
    '/blacklist': (_) => const BlacklistScreen(),
    '/report': (_) => const ReportScreen(),
    '/change-password': (_) => const ChangePasswordScreen(),
    '/my-teams': (_) => const MyTeamsScreen(),
    '/team-approvals': (_) => const TeamApprovalsScreen(),
    '/friend-picker': (_) => const FriendPickerScreen(),
    '/tag-users': (_) => const TagUsersScreen(),
    '/image-viewer': (_) => const ImageViewerScreen(),
    '/join-answer': (_) => const JoinAnswerScreen(),
    '/join-password': (_) => const JoinPasswordScreen(),
    '/edit-team': (_) => const EditTeamScreen(),
  };

  static Widget _buildMainTab(int index) {
    return switch (index) {
      0 => const PlazaScreen(key: ValueKey('tab_plaza')),
      1 => const RecommendScreen(key: ValueKey('tab_recommend')),
      2 => const TeamsScreen(key: ValueKey('tab_teams')),
      3 => const MessagesScreen(key: ValueKey('tab_messages')),
      4 => const MeScreen(key: ValueKey('tab_me')),
      _ => const PlazaScreen(key: ValueKey('tab_plaza')),
    };
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '/splash';
    if (name.startsWith('/') && name.length > 1) {
      final key = name.substring(1);
      final tabIdx = kMainTabKeys.indexOf(key);
      if (tabIdx != -1) {
        return UniSlidePageRoute<void>(
          settings: settings,
          builder: (_) => MainTabsShell(initialIndex: tabIdx),
        );
      }
    }
    final builder = _routes[name] ?? _routes['/splash']!;
    return UniSlidePageRoute<dynamic>(
      settings: settings,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(realtimeLifecycleProvider);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          navigatorKey: appNavigatorKey,
          title: 'UniLink · 日光会客厅',
          debugShowCheckedModeBanner: false,
          theme: buildUniTheme(Brightness.light),
          darkTheme: buildUniTheme(Brightness.dark),
          themeMode: mode,
          initialRoute: '/splash',
          onGenerateInitialRoutes: (initialRoute) => [
            _onGenerateRoute(RouteSettings(name: initialRoute)),
          ],
          onGenerateRoute: _onGenerateRoute,
          scrollBehavior: const _UniScrollBehavior(),
          builder: (context, child) {
            final size = MediaQuery.sizeOf(context);
            final w = math.min(size.width, 390.0);
            return ColoredBox(
              color: UniColors.of(context).bg2,
              child: Center(
                child: SizedBox(
                  width: w,
                  height: size.height,
                  child: ClipRect(child: child),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _UniScrollBehavior extends MaterialScrollBehavior {
  const _UniScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

/// 常驻主导航壳层：底部导航固定不动，仅中间内容区按 Tab 顺序方向性水平滑动。
class MainTabsShell extends StatefulWidget {
  final int initialIndex;
  const MainTabsShell({super.key, this.initialIndex = 0});

  @override
  State<MainTabsShell> createState() => _MainTabsShellState();
}

class _MainTabsShellState extends State<MainTabsShell>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late Widget _currentWidget;
  Widget? _outgoingWidget;
  double _direction = 1.0; // 1.0: 向右切（新页从右入），-1.0: 向左切（新页从左入）
  late final AnimationController _controller;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, kMainTabKeys.length - 1);
    _currentWidget = UniLinkApp._buildMainTab(_currentIndex);
    _controller = AnimationController(
      vsync: this,
      duration: kUniSlideDuration,
      value: 1.0,
    );
    _curved = CurvedAnimation(parent: _controller, curve: kUniSlideCurve);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _outgoingWidget != null && mounted) {
        setState(() => _outgoingWidget = null);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _switchTo(int nextIndex) {
    final clamped = nextIndex.clamp(0, kMainTabKeys.length - 1);
    if (clamped == _currentIndex) return;
    setState(() {
      _direction = clamped > _currentIndex ? 1.0 : -1.0;
      _outgoingWidget = _currentWidget;
      _currentIndex = clamped;
      _currentWidget = UniLinkApp._buildMainTab(_currentIndex);
    });
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final incomingOffset = Tween<Offset>(
      begin: Offset(_direction, 0.0),
      end: Offset.zero,
    ).animate(_curved);
    final outgoingOffset = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(-_direction, 0.0),
    ).animate(_curved);

    return MainTabsScope(
      currentIndex: _currentIndex,
      onSelectIndex: _switchTo,
      child: UniScaffold(
        homeBar: false,
        bottom: BottomNav(active: kMainTabKeys[_currentIndex]),
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_outgoingWidget != null)
                IgnorePointer(
                  child: SlideTransition(
                    position: outgoingOffset,
                    child: _outgoingWidget!,
                  ),
                ),
              SlideTransition(
                position: _outgoingWidget == null
                    ? const AlwaysStoppedAnimation(Offset.zero)
                    : incomingOffset,
                child: _currentWidget,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
