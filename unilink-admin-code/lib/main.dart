import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'theme.dart';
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

  static final Map<String, WidgetBuilder> _routes = {
    '/': (_) => const AdminOverviewScreen(),
    '/login': (_) => const AdminLoginScreen(),
    '/reports': (_) => const AdminReportsScreen(),
    '/users': (_) => const AdminUsersScreen(),
    '/posts': (_) => const AdminPostsScreen(),
    '/teams': (_) => const AdminTeamsScreen(),
    '/tags': (_) => const AdminTagsScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniLink 管理后台',
      debugShowCheckedModeBanner: false,
      theme: buildUniTheme(Brightness.light),
      darkTheme: buildUniTheme(Brightness.dark),
      themeMode: ThemeMode.light,
      initialRoute: '/',
      routes: _routes,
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
