import 'package:flutter/material.dart';

/// 会客厅的灯光：App 内切换，首页面跳转时保持。
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

void toggleAppTheme() {
  appThemeMode.value =
      appThemeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
}
