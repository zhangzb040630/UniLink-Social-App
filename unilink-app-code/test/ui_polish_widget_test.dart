import 'package:design_app/core/utils/format_utils.dart';
import 'package:design_app/screens/create_team_screen.dart';
import 'package:design_app/screens/publish_screen.dart';
import 'package:design_app/theme.dart';
import 'package:design_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildUniTheme(Brightness.light),
      home: child,
    ),
  );
}

void main() {
  testWidgets('FieldLabel and UniTextField enforce 16px label vs 13px placeholder hierarchy', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel('队伍名称', hint: '· 选填'),
              UniTextField(hint: '给这个小局起个名字'),
            ],
          ),
        ),
      ),
    );

    final textWidget = tester.widget<Text>(
      find.descendant(of: find.byType(FieldLabel), matching: find.byType(Text)),
    );
    final rootSpan = textWidget.textSpan! as TextSpan;
    final children = rootSpan.children!.cast<TextSpan>();
    expect(children[0].text, '队伍名称');
    expect(children[0].style?.fontSize, 16);
    expect(children[0].style?.fontWeight, FontWeight.w600);
    expect(children[0].style?.color, UniColors.light.ink);
    expect(children[1].text?.trim(), '· 选填');
    expect(children[1].style?.fontSize, 12);

    final tf = tester.widget<TextField>(find.byType(TextField));
    expect(tf.style?.fontSize, 15);
    expect(tf.decoration?.hintStyle?.fontSize, 13);
    expect(tf.decoration?.hintStyle?.fontWeight, FontWeight.w400);
    expect(tf.decoration?.hintStyle?.color, UniColors.light.placeholder);
  });

  testWidgets('UniDateTimePickerField is read-only, formats selected value, and supports clear', (tester) async {
    var tapped = 0;
    var cleared = 0;
    final dt = DateTime(2026, 12, 31, 18, 30);

    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: UniDateTimePickerField(
            value: null,
            hint: '请选择日期时间',
            onTap: () => tapped++,
            onClear: () => cleared++,
          ),
        ),
      ),
    );

    expect(find.byType(TextField), findsNothing);
    expect(find.text('请选择日期时间'), findsOneWidget);
    await tester.tap(find.text('请选择日期时间'));
    expect(tapped, 1);

    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: UniDateTimePickerField(
            value: dt,
            hint: '请选择日期时间',
            onTap: () => tapped++,
            onClear: () => cleared++,
          ),
        ),
      ),
    );

    expect(find.text(formatDateTimeYmdHm(dt)), findsOneWidget);
    expect(find.text('2026-12-31 18:30'), findsOneWidget);

    final clearFinder = find.byWidgetPredicate(
      (w) => w is AppIcon && w.name == 'x-outline',
    );
    expect(clearFinder, findsOneWidget);
    await tester.tap(clearFinder);
    expect(cleared, 1);
  });

  testWidgets('CreateTeamScreen removes intro hint, uses single date-time picker and compact maxMembers field',
      (tester) async {
    await tester.pumpWidget(_wrap(const CreateTeamScreen()));

    expect(find.textContaining('不用很正式'), findsNothing);
    expect(find.text('选择'), findsNothing);
    expect(find.text('YYYY-MM-DD'), findsNothing);
    expect(find.text('HH:mm'), findsNothing);
    expect(find.text('请选择日期时间'), findsOneWidget);
    expect(find.byType(UniDateTimePickerField), findsOneWidget);

    final limitFieldFinder = find.byWidgetPredicate(
      (w) => w is UniTextField && w.hint == '不填则不限',
    );
    expect(limitFieldFinder, findsOneWidget);
    final limitSize = tester.getSize(limitFieldFinder);
    expect(limitSize.width, lessThanOrEqualTo(112));
  });

  testWidgets('PublishScreen removes intro hint and uses read-only expire picker', (tester) async {
    await tester.pumpWidget(_wrap(const PublishScreen()));

    expect(find.textContaining('不用写得漂亮'), findsNothing);
    expect(find.text('让这条动态过期'), findsNothing);
    expect(find.text('设置过期时间'), findsOneWidget);
    expect(find.byType(UniDateTimePickerField), findsNothing);

    // 打开过期时间开关
    final switchRow = find.ancestor(
      of: find.text('设置过期时间'),
      matching: find.byType(Row),
    );
    final toggleFinder = find.descendant(
      of: switchRow,
      matching: find.byType(GestureDetector),
    );
    await tester.ensureVisible(toggleFinder);
    await tester.pumpAndSettle();
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    expect(find.byType(UniDateTimePickerField), findsOneWidget);
    expect(find.text('请选择日期时间'), findsOneWidget);
    expect(find.text('选择'), findsNothing);
    expect(find.text('YYYY-MM-DD'), findsNothing);
    expect(find.text('HH:mm'), findsNothing);
  });

  testWidgets('Chat multiline UniTextField grows up to 5 lines and resets to single line on clear',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: SizedBox(
            width: 300,
            child: UniTextField(
              controller: controller,
              hint: '说点什么…',
              minLines: 1,
              maxLines: 5,
              borderRadius: 16,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
            ),
          ),
        ),
      ),
    );

    final singleHeight = tester.getSize(find.byType(UniTextField)).height;

    controller.text = '第一行\n第二行\n第三行';
    await tester.pump();
    final threeLineHeight = tester.getSize(find.byType(UniTextField)).height;
    expect(threeLineHeight, greaterThan(singleHeight));

    controller.text = '1\n2\n3\n4\n5';
    await tester.pump();
    final fiveLineHeight = tester.getSize(find.byType(UniTextField)).height;
    expect(fiveLineHeight, greaterThan(threeLineHeight));

    controller.text = '1\n2\n3\n4\n5\n6\n7\n8';
    await tester.pump();
    final eightLineHeight = tester.getSize(find.byType(UniTextField)).height;
    expect(eightLineHeight, equals(fiveLineHeight));

    controller.clear();
    await tester.pump();
    final resetHeight = tester.getSize(find.byType(UniTextField)).height;
    expect(resetHeight, equals(singleHeight));
  });
}
