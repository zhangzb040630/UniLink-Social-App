import 'package:flutter_test/flutter_test.dart';
import 'package:unilink_admin/main.dart';

void main() {
  testWidgets('UniLink admin starts at the overview screen', (tester) async {
    await tester.pumpWidget(const UniLinkAdminApp());
    await tester.pump();
    expect(find.text('UniLink'), findsOneWidget);
  });
}
