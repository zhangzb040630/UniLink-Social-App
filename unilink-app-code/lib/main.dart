import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_state.dart';
import 'core/navigation/app_navigator.dart';
import 'features/chat/providers/realtime_providers.dart';
import 'theme.dart';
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
          routes: _routes,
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
