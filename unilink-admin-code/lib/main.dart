import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'theme.dart';
import 'state/admin_store.dart';
import 'widgets/admin_ui.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_overview_screen.dart';
import 'screens/admin_reports_screen.dart';
import 'screens/admin_users_screen.dart';
import 'screens/admin_posts_screen.dart';
import 'screens/admin_teams_screen.dart';
import 'screens/admin_tags_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UniLinkAdminApp());
}

class UniLinkAdminApp extends StatelessWidget {
  const UniLinkAdminApp({super.key});

  static final Map<String, (String, WidgetBuilder)> adminPages = {
    '/': ('概览', (_) => const AdminOverviewScreen()),
    '/reports': ('举报管理', (_) => const AdminReportsScreen()),
    '/users': ('用户管理', (_) => const AdminUsersScreen()),
    '/posts': ('动态管理', (_) => const AdminPostsScreen()),
    '/teams': ('队伍管理', (_) => const AdminTeamsScreen()),
    '/tags': ('标签管理', (_) => const AdminTagsScreen()),
  };

  static PageRoute<void> _instantRoute(RouteSettings settings, WidgetBuilder builder) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => builder(context),
    );
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '/login';
    if (name == '/login') {
      return _instantRoute(settings, (_) => const AdminLoginScreen());
    }
    return _instantRoute(
      settings,
      (_) => AdminWorkspace(initialRoute: name, pages: adminPages),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: adminNavigatorKey,
      title: 'UniLink 管理后台',
      debugShowCheckedModeBanner: false,
      theme: buildUniTheme(Brightness.light),
      darkTheme: buildUniTheme(Brightness.dark),
      themeMode: ThemeMode.light,
      initialRoute: '/login',
      onGenerateInitialRoutes: (initialRoute) => [
        _instantRoute(
          const RouteSettings(name: '/login'),
          (_) => const AdminLoginScreen(),
        ),
      ],
      onGenerateRoute: _onGenerateRoute,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final w = math.max(constraints.maxWidth, 1180.0);
            if (constraints.maxWidth < 1180) {
              return ColoredBox(
                color: UniColors.of(context).bg,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: w, height: constraints.maxHeight, child: child),
                ),
              );
            }
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
