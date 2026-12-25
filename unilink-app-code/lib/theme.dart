import 'package:flutter/material.dart';

/// UniLink · 日光会客厅的色彩角色，数值直接取自 design/unilink-app/tokens.css。
class UniColors {
  final Color bg;
  final Color bg2;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color ink;
  final Color ink2;
  final Color muted;
  final Color line;
  final Color lineStrong;
  final Color primary;
  final Color primaryHover;
  final Color primaryInk;
  final Color primarySoft;
  final Color primarySoftInk;
  final Color sun;
  final Color sunInk;
  final Color sunSoft;
  final Color sunSoftInk;
  final Color sunLine;
  final Color coral;
  final Color coralInk;
  final Color coralSoft;
  final Color sage;
  final Color sageInk;
  final Color sageSoft;
  final Color danger;
  final Color dangerSoft;
  final Color scrim;
  final Color note;
  final Color tape;
  final Color sceneEyebrow;

  const UniColors({
    required this.bg,
    required this.bg2,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.primary,
    required this.primaryHover,
    required this.primaryInk,
    required this.primarySoft,
    required this.primarySoftInk,
    required this.sun,
    required this.sunInk,
    required this.sunSoft,
    required this.sunSoftInk,
    required this.sunLine,
    required this.coral,
    required this.coralInk,
    required this.coralSoft,
    required this.sage,
    required this.sageInk,
    required this.sageSoft,
    required this.danger,
    required this.dangerSoft,
    required this.scrim,
    required this.note,
    required this.tape,
    required this.sceneEyebrow,
  });

  static const light = UniColors(
    bg: Color(0xFFF4EEE2),
    bg2: Color(0xFFECE3D3),
    surface: Color(0xFFFFFCF5),
    surface2: Color(0xFFF1E8D8),
    surface3: Color(0xFFE8DDCA),
    ink: Color(0xFF17223B),
    ink2: Color(0xFF3D4860),
    muted: Color(0xFF596276),
    line: Color(0x1F17223B),
    lineStrong: Color(0x3817223B),
    primary: Color(0xFF2348D8),
    primaryHover: Color(0xFF1C3CC0),
    primaryInk: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE1E7FB),
    primarySoftInk: Color(0xFF1C3CC0),
    sun: Color(0xFFFFD34E),
    sunInk: Color(0xFF17223B),
    sunSoft: Color(0xFFFFF0BD),
    sunSoftInk: Color(0xFF17223B),
    sunLine: Color(0x2E17223B),
    coral: Color(0xFFFF6A3D),
    coralInk: Color(0xFF943519),
    coralSoft: Color(0xFFFFE3D7),
    sage: Color(0xFF2C755B),
    sageInk: Color(0xFF1F5A44),
    sageSoft: Color(0xFFDCEFE5),
    danger: Color(0xFFB33828),
    dangerSoft: Color(0xFFFBE3DC),
    scrim: Color(0x7A0C1220),
    note: Color(0xFFFFFAF0),
    tape: Color(0xADE3AA3C),
    sceneEyebrow: Color(0xFF2348D8),
  );

  static const dark = UniColors(
    bg: Color(0xFF0E172B),
    bg2: Color(0xFF0B1323),
    surface: Color(0xFF152039),
    surface2: Color(0xFF1B2944),
    surface3: Color(0xFF263654),
    ink: Color(0xFFF7F1E4),
    ink2: Color(0xFFCBD3E2),
    muted: Color(0xFFA6B1C7),
    line: Color(0x21F7F1E4),
    lineStrong: Color(0x3BF7F1E4),
    primary: Color(0xFF96AEFF),
    primaryHover: Color(0xFFA9BDFF),
    primaryInk: Color(0xFF0D1830),
    primarySoft: Color(0x2996AEFF),
    primarySoftInk: Color(0xFFC8D4FF),
    sun: Color(0xFFFFD56E),
    sunInk: Color(0xFF17223B),
    sunSoft: Color(0x29FFD56E),
    sunSoftInk: Color(0xFFFFDC91),
    sunLine: Color(0x42FFD56E),
    coral: Color(0xFFFF8A63),
    coralInk: Color(0xFFFFC4AD),
    coralSoft: Color(0x29FF8A63),
    sage: Color(0xFF82C9AA),
    sageInk: Color(0xFFA5DAC0),
    sageSoft: Color(0x2682C9AA),
    danger: Color(0xFFFF9D8B),
    dangerSoft: Color(0x29FF7864),
    scrim: Color(0x99000000),
    note: Color(0xFF1B2942),
    tape: Color(0x94FFCC6D),
    sceneEyebrow: Color(0xFFFFD56E),
  );

  static UniColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  List<BoxShadow> get shadowSm => [
        BoxShadow(
          color: _isDark ? const Color(0x3D000000) : const Color(0x0F30230F),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: _isDark ? const Color(0x2E000000) : const Color(0x0A30230F),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  List<BoxShadow> get shadowMd => [
        BoxShadow(
          color: _isDark ? const Color(0x57000000) : const Color(0x1C30230F),
          blurRadius: _isDark ? 36 : 34,
          offset: const Offset(0, 14),
        ),
        BoxShadow(
          color: _isDark ? const Color(0x38000000) : const Color(0x0D30230F),
          blurRadius: _isDark ? 10 : 8,
          offset: const Offset(0, 3),
        ),
      ];

  List<BoxShadow> get shadowBar => [
        BoxShadow(
          color: _isDark ? const Color(0x5C000000) : const Color(0x2130230F),
          blurRadius: 26,
          offset: const Offset(0, 8),
        ),
      ];

  List<BoxShadow> get buttonEdge => [
        BoxShadow(
          color: _isDark ? const Color(0x4D000000) : const Color(0x3317223B),
          offset: const Offset(0, 3),
        ),
      ];

  bool get _isDark => identical(this, UniColors.dark);

  Color get placeholder => _isDark ? const Color(0xFF818EA6) : const Color(0xFF9CA3AF);
}

extension UniContext on BuildContext {
  UniColors get c => UniColors.of(this);
  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;
}

TextStyle uiSans({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double? letterSpacing,
  TextOverflow? overflow,
  int? maxLines,
}) =>
    TextStyle(
      fontFamily: 'NotoSansSC',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      overflow: overflow,
      leadingDistribution: TextLeadingDistribution.even,
      decoration: TextDecoration.none,
    );

TextStyle uiSerif({
  double size = 28,
  FontWeight weight = FontWeight.w800,
  Color? color,
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: 'NotoSerifSC',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
      decoration: TextDecoration.none,
    );

ThemeData buildUniTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? UniColors.dark : UniColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.primary,
    brightness: brightness,
  ).copyWith(
    primary: c.primary,
    onPrimary: c.primaryInk,
    secondary: c.sun,
    onSecondary: c.sunInk,
    surface: c.surface,
    onSurface: c.ink,
    error: c.danger,
    onError: c.primaryInk,
    outline: c.lineStrong,
    outlineVariant: c.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'NotoSansSC',
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    dividerColor: c.line,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink).copyWith(
          bodyMedium: uiSans(size: 16, color: c.ink, height: 1.65),
          bodySmall: uiSans(size: 13, color: c.muted, height: 1.6),
          titleLarge: uiSerif(size: 28, color: c.ink, height: 1.22, letterSpacing: -0.8),
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: uiSans(size: 13, weight: FontWeight.w400, color: c.placeholder, height: 1.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.lineStrong, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.danger, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.danger, width: 1.5),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primarySoft,
      selectionHandleColor: c.primary,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: UniHorizontalPageTransitionsBuilder(),
        TargetPlatform.iOS: UniHorizontalPageTransitionsBuilder(),
        TargetPlatform.windows: UniHorizontalPageTransitionsBuilder(),
        TargetPlatform.linux: UniHorizontalPageTransitionsBuilder(),
        TargetPlatform.macOS: UniHorizontalPageTransitionsBuilder(),
      },
    ),
  );
}

const Cubic kUniSlideCurve = Cubic(0.25, 0.46, 0.45, 0.94);
const Duration kUniSlideDuration = Duration(milliseconds: 240);

/// 全局水平滑动切页过渡：新页自右侧滑入，旧页轻微向左退让，外层 ClipRect 防止横向溢出。
class UniHorizontalPageTransitionsBuilder extends PageTransitionsBuilder {
  const UniHorizontalPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final primaryOffset = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: kUniSlideCurve, reverseCurve: kUniSlideCurve));
    final secondaryOffset = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.28, 0.0),
    ).animate(CurvedAnimation(parent: secondaryAnimation, curve: kUniSlideCurve, reverseCurve: kUniSlideCurve));

    return ClipRect(
      child: SlideTransition(
        position: secondaryOffset,
        child: SlideTransition(
          position: primaryOffset,
          child: child,
        ),
      ),
    );
  }
}

/// 统一命名的水平滑动路由（250ms 入场 / 240ms 返回），避免旧版从下而上淡入。
class UniSlidePageRoute<T> extends PageRouteBuilder<T> {
  UniSlidePageRoute({
    required WidgetBuilder builder,
    super.settings,
    Duration duration = const Duration(milliseconds: 250),
    Duration reverseDuration = kUniSlideDuration,
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: reverseDuration,
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final primaryOffset = Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: kUniSlideCurve, reverseCurve: kUniSlideCurve),
            );
            final secondaryOffset = Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.28, 0.0),
            ).animate(
              CurvedAnimation(
                parent: secondaryAnimation,
                curve: kUniSlideCurve,
                reverseCurve: kUniSlideCurve,
              ),
            );
            return ClipRect(
              child: SlideTransition(
                position: secondaryOffset,
                child: SlideTransition(
                  position: primaryOffset,
                  child: child,
                ),
              ),
            );
          },
        );
}

const double kPageX = 20;
const double kRadiusSm = 12;
const double kRadiusMd = 16;
const double kRadiusLg = 20;
const double kRadiusXl = 24;
const double kRadius2xl = 28;
