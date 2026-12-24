import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unilink_admin/main.dart';
import 'package:unilink_admin/theme.dart';
import 'package:unilink_admin/widgets/admin_ui.dart';

void main() {
  testWidgets('UniLink admin starts at the login screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const UniLinkAdminApp());
    await tester.pump();
    expect(find.text('管理员登录'), findsOneWidget);
    expect(find.text('UniLink'), findsOneWidget);
  });

  testWidgets('login username and password fields share exact height and width, toggle obscure works', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const UniLinkAdminApp());
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    final usernameSize = tester.getSize(fields.at(0));
    final passwordSize = tester.getSize(fields.at(1));
    expect(usernameSize.height, equals(46.0));
    expect(passwordSize.height, equals(46.0));
    expect(usernameSize.width, equals(passwordSize.width));

    final buttonSize = tester.getSize(find.widgetWithText(InkWell, '进入后台'));
    expect(usernameSize.width, equals(buttonSize.width));

    final passwordFieldBefore = tester.widget<TextField>(fields.at(1));
    expect(passwordFieldBefore.obscureText, isTrue);

    await tester.tap(find.byType(IconButton));
    await tester.pump();

    final passwordFieldAfter = tester.widget<TextField>(fields.at(1));
    expect(passwordFieldAfter.obscureText, isFalse);
  });

  testWidgets('AdminWorkspace switches content instantaneously and keeps sidebar/topbar mounted', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: AdminWorkspace(
          initialRoute: '/',
          pages: {
            '/': ('概览', (_) => const AdminShell(active: '/', crumb: '概览', child: Text('PAGE_OVERVIEW'))),
            '/reports': ('举报管理', (_) => const AdminShell(active: '/reports', crumb: '举报管理', child: Text('PAGE_REPORTS'))),
            '/users': ('用户管理', (_) => const AdminShell(active: '/users', crumb: '用户管理', child: Text('PAGE_USERS'))),
          },
        ),
      ),
    );
    await tester.pump();

    final sidebarElement = tester.element(find.byType(AdminSidebar));
    final topbarElement = tester.element(find.byType(AdminTopbar));
    expect(find.text('PAGE_OVERVIEW'), findsOneWidget);
    expect(find.text('PAGE_REPORTS'), findsNothing);

    await tester.tap(find.text('举报管理'));
    await tester.pump();

    // Instant switch without overlapping old/new page content
    expect(find.text('PAGE_OVERVIEW'), findsNothing);
    expect(find.text('PAGE_REPORTS'), findsOneWidget);
    // Sidebar & topbar remain the exact same mounted elements
    expect(identical(tester.element(find.byType(AdminSidebar)), sidebarElement), isTrue);
    expect(identical(tester.element(find.byType(AdminTopbar)), topbarElement), isTrue);

    await tester.tap(find.text('用户管理'));
    await tester.pump();
    expect(find.text('PAGE_REPORTS'), findsNothing);
    expect(find.text('PAGE_USERS'), findsOneWidget);
    expect(identical(tester.element(find.byType(AdminSidebar)), sidebarElement), isTrue);
    expect(identical(tester.element(find.byType(AdminTopbar)), topbarElement), isTrue);
  });
}
