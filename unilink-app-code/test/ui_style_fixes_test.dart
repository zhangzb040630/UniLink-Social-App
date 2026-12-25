import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_app/core/providers.dart';
import 'package:design_app/core/storage/token_storage.dart';
import 'package:design_app/features/auth/data/auth_repository.dart';
import 'package:design_app/features/auth/models/auth_models.dart';
import 'package:design_app/features/auth/providers/session_provider.dart';
import 'package:design_app/features/chat/providers/realtime_providers.dart';
import 'package:design_app/main.dart';
import 'package:design_app/screens/create_team_screen.dart';
import 'package:design_app/screens/edit_profile_screen.dart';
import 'package:design_app/screens/messages_screen.dart';
import 'package:design_app/theme.dart';
import 'package:design_app/widgets/common.dart';
import 'package:design_app/widgets/image_cropper_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyInboxController extends InboxController {
  @override
  InboxState build() => const InboxState(
        conversationsLoaded: true,
        notificationsLoaded: true,
      );

  @override
  Future<void> refreshAll({bool silent = false}) async {}

  @override
  Future<void> refreshConversations({bool silent = false}) async {}

  @override
  Future<void> refreshNotifications({bool silent = false}) async {}
}

class _SeededSessionController extends SessionController {
  final MeUser _user;
  _SeededSessionController(this._user);

  @override
  AuthState build() => AuthState.authenticated(_user);

  @override
  Future<MeUser?> refreshMe() async => _user;
}

class _StubAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<Uint8List> _samplePngBytes({int width = 300, int height = 200}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFF2348D8),
  );
  final picture = recorder.endRecording();
  final img = await picture.toImage(width, height);
  try {
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    img.dispose();
    picture.dispose();
  }
}

void main() {
  testWidgets('UniScaffold and BottomNav remove fake 9:41 status bar and honor SafeArea padding',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          inboxProvider.overrideWith(_EmptyInboxController.new),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 44, bottom: 34),
            ),
            child: MainScaffold(
              active: 'plaza',
              child: Text('顶部内容'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('9:41'), findsNothing);
    // 顶部内容应避开 44px 状态栏（留出 top + 6 = 50px）
    expect(tester.getTopLeft(find.text('顶部内容')).dy, greaterThanOrEqualTo(50));
    // 底部导航栏容器应高于 34px 小白条
    final navCardTop = tester.getBottomLeft(find.text('广场')).dy;
    expect(844 - navCardTop, greaterThanOrEqualTo(42));
  });

  testWidgets('Theme uses UniHorizontalPageTransitionsBuilder and MainTabsShell keeps BottomNav fixed',
      (tester) async {
    final theme = buildUniTheme(Brightness.light);
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.macOS,
    ]) {
      expect(
        theme.pageTransitionsTheme.builders[platform],
        isA<UniHorizontalPageTransitionsBuilder>(),
      );
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          inboxProvider.overrideWith(_EmptyInboxController.new),
        ],
        child: MaterialApp(
          theme: theme,
          home: const SizedBox(
            width: 390,
            height: 844,
            child: MainTabsShell(initialIndex: 3), // 消息
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bottomNavBefore = tester.getRect(find.byType(BottomNav));
    // 从 消息(3) 切到 我的(4)
    await tester.tap(find.text('我的'));
    await tester.pump(const Duration(milliseconds: 100));
    final bottomNavMid = tester.getRect(find.byType(BottomNav));
    expect(bottomNavMid, equals(bottomNavBefore));

    await tester.pumpAndSettle();
    final bottomNavAfter = tester.getRect(find.byType(BottomNav));
    expect(bottomNavAfter, equals(bottomNavBefore));
    expect(find.text('我的会客厅'), findsOneWidget);
  });

  testWidgets('MessagesScreen empty conversation card stretches to match SegmentedTabs width',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          inboxProvider.overrideWith(_EmptyInboxController.new),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const SizedBox(
            width: 390,
            height: 844,
            child: MessagesScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tabsRect = tester.getRect(find.byType(SegmentedTabs));
    final emptyCardFinder = find.ancestor(
      of: find.text('还没有对话'),
      matching: find.byType(UniCard),
    );
    expect(emptyCardFinder, findsOneWidget);
    final cardRect = tester.getRect(emptyCardFinder);
    expect(cardRect.left, closeTo(tabsRect.left, 0.5));
    expect(cardRect.right, closeTo(tabsRect.right, 0.5));
    expect(cardRect.width, closeTo(tabsRect.width, 0.5));
  });

  testWidgets('EditProfileScreen birthday uses read-only date-only picker and supports clear',
      (tester) async {
    const user = MeUser(
      id: 7,
      username: 'tester',
      phone: '13800000001',
      role: 'USER',
      onboardingDone: true,
      profile: UserProfileModel(
        userId: 7,
        nickname: '小测试',
        gender: 'FEMALE',
        birthday: '2001-05-20',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
          sessionProvider.overrideWith(() => _SeededSessionController(user)),
        ],
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const EditProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pickerFinder = find.byType(UniDateTimePickerField);
    expect(pickerFinder, findsOneWidget);
    final picker = tester.widget<UniDateTimePickerField>(pickerFinder);
    expect(picker.dateOnly, isTrue);
    expect(find.text('2001-05-20'), findsOneWidget);

    // 生日区域内不应出现 TextField
    expect(
      find.descendant(of: pickerFinder, matching: find.byType(TextField)),
      findsNothing,
    );

    // 清除按钮
    final clearBtn = find.descendant(
      of: pickerFinder,
      matching: find.byWidgetPredicate((w) => w is AppIcon && w.name == 'x-outline'),
    );
    expect(clearBtn, findsOneWidget);
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();
    expect(find.text('请选择生日（选填）'), findsOneWidget);
  });

  testWidgets('CreateTeamScreen member limit field is compact (88-100px) and centered',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildUniTheme(Brightness.light),
          home: const CreateTeamScreen(),
        ),
      ),
    );

    final limitFinder = find.byWidgetPredicate(
      (w) => w is UniTextField && w.hint == '不填则不限',
    );
    expect(limitFinder, findsOneWidget);
    final limitWidth = tester.getSize(limitFinder).width;
    expect(limitWidth, greaterThanOrEqualTo(88));
    expect(limitWidth, lessThanOrEqualTo(100));

    final innerTextField = tester.widget<TextField>(
      find.descendant(of: limitFinder, matching: find.byType(TextField)),
    );
    expect(innerTextField.textAlign, TextAlign.center);
  });

  testWidgets('showImageCropperModal displays content aspect chips and returns CroppedImageResult',
      (tester) async {
    final sample = await tester.runAsync(() => _samplePngBytes(width: 300, height: 200));
    CroppedImageResult? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showImageCropperModal(
                  ctx,
                  imageBytes: sample!,
                  filename: 'photo.jpg',
                  cropShape: CropShape.rect,
                  aspectOptions: kContentCropAspectOptions,
                  title: '裁剪照片',
                  maxOutputDimension: 400,
                );
              },
              child: const Text('open-crop'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-crop'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('裁剪照片'), findsOneWidget);
    expect(find.text('原图'), findsOneWidget);
    expect(find.text('1:1'), findsOneWidget);
    expect(find.text('4:3'), findsOneWidget);
    expect(find.text('16:9'), findsOneWidget);

    await tester.tap(find.text('16:9'));
    await tester.pump();
    await tester.tap(find.text('确认使用'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.filename, 'photo.png');
    expect(validatePickedImageBytes(result!.bytes), isNull);
    expect(result!.width, greaterThan(0));
    expect(result!.height, greaterThan(0));
    expect(result!.width / result!.height, closeTo(16 / 9, 0.08));
  });
}
