import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_app/core/navigation/route_args.dart';
import 'package:design_app/core/network/page_result.dart';
import 'package:design_app/core/providers.dart';
import 'package:design_app/core/storage/token_storage.dart';
import 'package:design_app/features/post/models/post_models.dart';
import 'package:design_app/features/user/data/user_repository.dart';
import 'package:design_app/features/user/models/user_models.dart';
import 'package:design_app/features/user/providers/user_providers.dart';
import 'package:design_app/screens/profile_screen.dart';
import 'package:design_app/theme.dart';
import 'package:design_app/widgets/common.dart';
import 'package:design_app/widgets/image_cropper_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _createSamplePngBytes({int width = 800, int height = 600}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFF2348D8),
  );
  canvas.drawCircle(
    Offset(width / 2, height / 2),
    (height / 3).toDouble(),
    Paint()..color = const Color(0xFFFFD34E),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

class _SafeFakeUserRepository implements UserRepository {
  final String relation;
  final String? coverUrl;

  _SafeFakeUserRepository({required this.relation, this.coverUrl});

  @override
  Future<UserHomeModel> getUserHome(int userId, {int page = 1}) async {
    return UserHomeModel(
      profile: UserCardModel(
        id: userId,
        nickname: '陈野',
        coverUrl: coverUrl,
        gender: 'MALE',
        age: 23,
        city: '杭州',
        school: '浙江大学',
        majorOrJob: '视觉传达',
        currentStatus: '今晚西湖慢跑',
      ),
      relation: relation,
      posts: const PageResult<PostCardModel>(list: [], total: 0, page: 1, pageSize: 20),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  int maxAttempts = 60,
}) async {
  for (var i = 0; i < maxAttempts; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
    if (condition()) return;
  }
}

void main() {
  test('validatePickedImageBytes accepts valid magic bytes and rejects invalid or oversized files', () {
    expect(validatePickedImageBytes(Uint8List(0)), isNotNull);
    expect(
      validatePickedImageBytes(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00]),
      ),
      isNull,
    );
    expect(
      validatePickedImageBytes(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00])),
      isNull,
    );
    expect(
      validatePickedImageBytes(
        Uint8List.fromList([
          0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00,
          0x57, 0x45, 0x42, 0x50,
        ]),
      ),
      isNull,
    );
    expect(
      validatePickedImageBytes(Uint8List.fromList('hello world'.codeUnits)),
      '仅支持 JPG、PNG、WebP 格式的图片。',
    );
    final oversized = Uint8List(kMaxPickedImageBytes + 1)
      ..setRange(0, 3, [0xFF, 0xD8, 0xFF]);
    expect(validatePickedImageBytes(oversized), '图片不能超过 10MB，请换一张再试。');
  });

  testWidgets('showImageCropperModal round mode cancel returns null and confirm returns square PNG',
      (tester) async {
    final sampleBytes = await tester.runAsync(() => _createSamplePngBytes(width: 800, height: 600));
    CroppedImageResult? cancelResult = CroppedImageResult(
      bytes: Uint8List(1),
      filename: 'placeholder.png',
      width: 1,
      height: 1,
    );
    CroppedImageResult? confirmResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () async {
                    cancelResult = await showImageCropperModal(
                      ctx,
                      imageBytes: sampleBytes!,
                      filename: 'avatar.jpg',
                      aspectRatio: 1.0,
                      cropShape: CropShape.round,
                      title: '裁剪头像',
                      maxOutputDimension: 512,
                    );
                  },
                  child: const Text('open-round-cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    confirmResult = await showImageCropperModal(
                      ctx,
                      imageBytes: sampleBytes!,
                      filename: 'avatar.jpg',
                      aspectRatio: 1.0,
                      cropShape: CropShape.round,
                      title: '裁剪头像',
                      maxOutputDimension: 512,
                    );
                  },
                  child: const Text('open-round-confirm'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-round-cancel'));
    await _pumpUntil(
      tester,
      () => find.text('裁剪头像').evaluate().isNotEmpty && find.byType(CircularProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.text('裁剪头像'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(cancelResult, isNull);

    await tester.tap(find.text('open-round-confirm'));
    await _pumpUntil(
      tester,
      () => find.text('裁剪头像').evaluate().isNotEmpty && find.byType(CircularProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.text('裁剪头像'), findsOneWidget);
    await tester.tap(find.text('确认使用'));
    await _pumpUntil(tester, () => confirmResult != null);
    await tester.pumpAndSettle();
    expect(confirmResult, isNotNull);
    expect(confirmResult!.width, confirmResult!.height);
    expect(confirmResult!.width, lessThanOrEqualTo(512));
    expect(validatePickedImageBytes(confirmResult!.bytes), isNull);
    expect(confirmResult!.filename, 'avatar.png');
  });

  testWidgets('showImageCropperModal rect mode confirm returns 16:9 PNG bytes', (tester) async {
    final sampleBytes = await tester.runAsync(() => _createSamplePngBytes(width: 800, height: 600));
    CroppedImageResult? confirmResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUniTheme(Brightness.light),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async {
                confirmResult = await showImageCropperModal(
                  ctx,
                  imageBytes: sampleBytes!,
                  filename: 'cover.jpg',
                  aspectRatio: 16 / 9,
                  cropShape: CropShape.rect,
                  title: '裁剪背景图',
                  maxOutputDimension: 1080,
                );
              },
              child: const Text('open-rect-confirm'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-rect-confirm'));
    await _pumpUntil(
      tester,
      () => find.text('裁剪背景图').evaluate().isNotEmpty && find.byType(CircularProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.text('裁剪背景图'), findsOneWidget);
    await tester.tap(find.text('确认使用'));
    await _pumpUntil(tester, () => confirmResult != null);
    await tester.pumpAndSettle();
    expect(confirmResult, isNotNull);
    expect(confirmResult!.width, greaterThan(confirmResult!.height));
    expect(confirmResult!.width / confirmResult!.height, closeTo(16 / 9, 0.05));
    expect(validatePickedImageBytes(confirmResult!.bytes), isNull);
    expect(confirmResult!.filename, 'cover.png');
  });

  testWidgets('ProfileScreen shows change-cover button only for SELF', (tester) async {
    Future<void> pumpProfile(String relation) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
            userRepositoryProvider.overrideWithValue(
              _SafeFakeUserRepository(relation: relation, coverUrl: null),
            ),
          ],
          child: MaterialApp(
            theme: buildUniTheme(Brightness.light),
            onGenerateRoute: (settings) {
              return MaterialPageRoute<void>(
                settings: const RouteSettings(
                  name: '/profile',
                  arguments: ProfileArgs(42),
                ),
                builder: (_) => const ProfileScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpProfile('SELF');
    expect(find.text('更换背景'), findsOneWidget);
    expect(find.text('编辑资料'), findsOneWidget);

    await pumpProfile('FRIEND');
    expect(find.text('更换背景'), findsNothing);
    expect(find.text('已是好友'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is FriendStatusIconButton && w.status == FriendActionStatus.friend,
      ),
      findsOneWidget,
    );

    await pumpProfile('NONE');
    expect(find.text('更换背景'), findsNothing);
    expect(find.text('加个好友'), findsOneWidget);
  });
}
