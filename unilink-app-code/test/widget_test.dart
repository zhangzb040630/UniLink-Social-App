import 'package:flutter_test/flutter_test.dart';
import 'package:design_app/main.dart';

void main() {
  testWidgets('UniLink starts at the splash screen', (tester) async {
    await tester.pumpWidget(const UniLinkApp());
    await tester.pump();
    expect(find.text('UniLink'), findsOneWidget);
  });
}
