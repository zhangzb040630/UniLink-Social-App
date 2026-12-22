import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_app/core/providers.dart';
import 'package:design_app/core/storage/token_storage.dart';
import 'package:design_app/main.dart';

void main() {
  testWidgets('UniLink starts at the splash screen and redirects to login without token', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
        ],
        child: const UniLinkApp(),
      ),
    );
    await tester.pump();
    expect(find.text('UniLink'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('进广场看看'), findsOneWidget);
  });
}
