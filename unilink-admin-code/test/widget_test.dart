import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unilink_admin/main.dart';

void main() {
  testWidgets('UniLink admin starts at the login screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const UniLinkAdminApp());
    await tester.pump();
    expect(find.text('管理员登录'), findsOneWidget);
    expect(find.text('UniLink'), findsOneWidget);
  });
}
