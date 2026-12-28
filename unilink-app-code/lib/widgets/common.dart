import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/config/app_config.dart';
import '../core/utils/format_utils.dart';
import '../features/chat/providers/realtime_providers.dart';
import '../theme.dart';

/* ───────────────────────────── Icon ───────────────────────────── */

class AppIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const AppIcon(this.name, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color ?? context.c.ink, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}

/* ───────────────────────────── Safe area & Scaffolds ───────────────────────────── */

/// 底部安全区占位：真机有小白条/导航栏时预留对应高度并加少量呼吸间距。
class UniBottomSafeGap extends StatelessWidget {
  final double minHeight;
  final double extra;
  const UniBottomSafeGap({super.key, this.minHeight = 12, this.extra = 8});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SizedBox(height: bottom > 0 ? bottom + extra : minHeight);
  }
}

/// 底部 5 个主 Tab 顺序常量：广场(0) → 推荐(1) → 队伍(2) → 消息(3) → 我的(4)。
const kMainTabKeys = ['plaza', 'recommend', 'teams', 'messages', 'me'];

/// 供常驻 MainTabsShell 向子页面提供方向性水平切换能力。
class MainTabsScope extends InheritedWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;

  const MainTabsScope({
    super.key,
    required this.currentIndex,
    required this.onSelectIndex,
    required super.child,
  });

  static MainTabsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MainTabsScope>();

  void switchToIndex(int index) {
    if (index < 0 || index >= kMainTabKeys.length || index == currentIndex) return;
    onSelectIndex(index);
  }

  void switchToKey(String key) {
    final idx = kMainTabKeys.indexOf(key);
    if (idx != -1) switchToIndex(idx);
  }

  @override
  bool updateShouldNotify(MainTabsScope oldWidget) =>
      oldWidget.currentIndex != currentIndex || oldWidget.onSelectIndex != onSelectIndex;
}

/// 在常驻主壳层内就地触发水平方向切换，否则回退为命名路由跳转。
void switchMainTab(BuildContext context, String key) {
  final scope = MainTabsScope.maybeOf(context);
  if (scope != null) {
    scope.switchToKey(key);
    return;
  }
  Navigator.of(context).pushReplacementNamed('/$key');
}

class UniScaffold extends StatelessWidget {
  final Widget child;
  final Widget? bottom;
  final bool homeBar;
  final bool showStatus;
  const UniScaffold({
    super.key,
    required this.child,
    this.bottom,
    this.homeBar = true,
    this.showStatus = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final isDark = context.isDarkTheme;
    final mediaPadding = MediaQuery.paddingOf(context);
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: c.bg,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: c.bg,
        body: ColoredBox(
          color: c.bg,
          child: Column(
            children: [
              if (showStatus)
                SizedBox(height: mediaPadding.top > 0 ? mediaPadding.top + 6.0 : 12.0),
              Expanded(child: child),
              if (bottom != null) bottom!,
              if (homeBar)
                SizedBox(height: mediaPadding.bottom > 0 ? mediaPadding.bottom : 8.0),
            ],
          ),
        ),
      ),
    );
  }
}

class MainScaffold extends StatelessWidget {
  final String active;
  final Widget child;
  const MainScaffold({super.key, required this.active, required this.child});
  @override
  Widget build(BuildContext context) {
    if (MainTabsScope.maybeOf(context) != null) {
      return child;
    }
    return UniScaffold(
      child: child,
      bottom: BottomNav(active: active),
      homeBar: false,
    );
  }
}

class BottomNav extends ConsumerWidget {
  final String active;
  const BottomNav({super.key, required this.active});

  static const _tabs = [
    ('plaza', '广场', 'layout-grid-outline'),
    ('recommend', '推荐', 'compass-outline'),
    ('teams', '队伍', 'users-outline'),
    ('messages', '消息', 'message-outline'),
    ('me', '我的', 'user-outline'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final totalUnread = ref.watch(totalUnreadCountProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      color: c.bg,
      padding: EdgeInsets.fromLTRB(14, 4, 14, bottomInset > 0 ? bottomInset + 8.0 : 12.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.line),
          boxShadow: c.shadowBar,
        ),
        child: Row(
          children: [
            for (final tab in _tabs)
              Expanded(child: _item(context, tab, totalUnread)),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, (String, String, String) tab, int totalUnread) {
    final c = context.c;
    final isOn = tab.$1 == active;
    final color = isOn ? c.primarySoftInk : c.muted;
    final badgeText = totalUnread > 99 ? '99+' : '$totalUnread';
    final item = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (!isOn) switchMainTab(context, tab.$1);
        },
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: isOn ? c.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AppIcon(tab.$3, size: 23, color: color),
                  if (tab.$1 == 'messages' && totalUnread > 0)
                    Positioned(
                      top: -9,
                      right: -13,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: c.coral,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [BoxShadow(color: c.surface, spreadRadius: 2)],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeText,
                          style: uiSans(
                            size: 12,
                            weight: FontWeight.w800,
                            color: c.sunInk,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                tab.$2,
                style: uiSans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: color,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return item;
  }
}

/* ───────────────────────────── Header / nav ───────────────────────────── */

class Kicker extends StatelessWidget {
  final String text;
  const Kicker(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(width: 6, height: 6, color: c.coral),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uiSans(
                size: 12,
                weight: FontWeight.w700,
                color: c.sceneEyebrow,
                height: 1.5,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String? kicker;
  final String title;
  final String? lead;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const PageHeader({
    super.key,
    this.kicker,
    required this.title,
    this.lead,
    this.trailing,
    this.padding = const EdgeInsets.only(top: 4, bottom: 14),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kicker != null) Kicker(kicker!),
                Text(
                  title,
                  style: uiSerif(
                    size: 28,
                    weight: FontWeight.w800,
                    color: c.ink,
                    height: 1.22,
                    letterSpacing: -0.84,
                  ),
                ),
                if (lead != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      lead!,
                      style: uiSans(size: 13, color: c.muted, height: 1.65),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class IconCircleButton extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;
  final bool solid;
  final Color? color;
  final Color? background;
  final Color? borderColor;
  final double size;
  const IconCircleButton(
    this.icon, {
    super.key,
    this.onTap,
    this.solid = false,
    this.color,
    this.background,
    this.borderColor,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = solid ? c.primary : (background ?? c.surface);
    final fg = solid ? c.primaryInk : (color ?? c.ink);
    return Semantics(
      button: true,
      child: Material(
        color: bg,
        shape: CircleBorder(side: BorderSide(color: solid ? c.primary : (borderColor ?? c.line))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: AppIcon(icon, size: 23, color: fg)),
          ),
        ),
      ),
    );
  }
}

enum FriendActionStatus { friend, pending }

/// 统一的好友状态图标标识（无文字）：
/// - [FriendActionStatus.friend]：已是好友（绿色对勾）
/// - [FriendActionStatus.pending]：已发送申请待通过（时钟图标）
class FriendStatusIconButton extends StatelessWidget {
  final FriendActionStatus status;
  final double size;
  final Color? background;
  final Color? borderColor;
  const FriendStatusIconButton({
    super.key,
    required this.status,
    this.size = 44,
    this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final isFriend = status == FriendActionStatus.friend;
    final iconName = isFriend ? 'check-outline' : 'clock-outline';
    final fg = isFriend ? c.sageInk : c.sunSoftInk;
    final bg = background ?? (isFriend ? c.sageSoft : c.sunSoft);
    final border = borderColor ?? (isFriend ? Colors.transparent : c.sunLine);
    final label = isFriend ? '已是好友' : '已申请，等待通过';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border),
          ),
          child: AppIcon(
            iconName,
            size: (size * 0.5).clamp(18.0, 24.0),
            color: fg,
          ),
        ),
      ),
    );
  }
}

class TopNav extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? titleWidget;
  final String leadingIcon;
  const TopNav({
    super.key,
    this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.titleWidget,
    this.leadingIcon = 'arrow-left-outline',
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 12),
      child: Row(
        children: [
          IconCircleButton(
            leadingIcon,
            onTap: onBack ??
                () {
                  final nav = Navigator.of(context);
                  if (nav.canPop()) nav.pop();
                  else nav.pushReplacementNamed('/plaza');
                },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: titleWidget ??
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: uiSans(
                        size: 18,
                        weight: FontWeight.w700,
                        color: c.ink,
                        height: 1.4,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: uiSans(
                          size: 12,
                          weight: FontWeight.w500,
                          color: c.muted,
                          height: 1.4,
                        ),
                      ),
                  ],
                ),
          ),
          const SizedBox(width: 8),
          trailing ?? const SizedBox(width: 44, height: 44),
        ],
      ),
    );
  }
}

/* ───────────────────────────── Buttons ───────────────────────────── */

enum UniButtonKind { primary, secondary, soft, sun, ghost, danger, success }

class UniButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final UniButtonKind kind;
  final String? icon;
  final String? trailingIcon;
  final bool small;
  final bool block;
  final bool disabled;
  final EdgeInsetsGeometry? padding;
  const UniButton(
    this.label, {
    super.key,
    this.onTap,
    this.kind = UniButtonKind.primary,
    this.icon,
    this.trailingIcon,
    this.small = false,
    this.block = false,
    this.disabled = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = Colors.transparent;
    Color fg = c.ink;
    Border? border;
    List<BoxShadow> shadow = const [];
    switch (kind) {
      case UniButtonKind.primary:
        bg = c.primary;
        fg = c.primaryInk;
        shadow = c.buttonEdge;
      case UniButtonKind.secondary:
        bg = c.surface;
        fg = c.ink;
        border = Border.all(color: c.lineStrong);
      case UniButtonKind.soft:
        bg = c.primarySoft;
        fg = c.primarySoftInk;
      case UniButtonKind.sun:
        bg = c.sun;
        fg = c.sunInk;
      case UniButtonKind.ghost:
        fg = c.ink2;
      case UniButtonKind.danger:
        bg = c.dangerSoft;
        fg = c.danger;
      case UniButtonKind.success:
        bg = c.sage;
        fg = c.primaryInk;
    }
    final button = Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: disabled ? null : onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: small ? 44 : 48),
            padding: padding ??
                EdgeInsets.symmetric(
                  horizontal: small ? 14 : 18,
                  vertical: small ? 9 : 10,
                ),
            decoration: BoxDecoration(
              color: bg,
              border: border,
              borderRadius: BorderRadius.circular(999),
              boxShadow: shadow,
            ),
            child: Row(
              mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: small ? 18 : 20, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uiSans(
                      size: small ? 13 : 14,
                      weight: FontWeight.w700,
                      color: fg,
                      height: 1.35,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  AppIcon(trailingIcon!, size: small ? 18 : 20, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return block ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class IconAction extends StatelessWidget {
  final String icon;
  final String label;
  final bool active;
  final Color? activeColor;
  final VoidCallback? onTap;
  const IconAction(
    this.icon,
    this.label, {
    super.key,
    this.active = false,
    this.activeColor,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = active ? (activeColor ?? c.coral) : c.muted;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(icon, size: 21, color: color),
                if (label.isNotEmpty) ...[
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: uiSans(
                      size: 12,
                      weight: FontWeight.w600,
                      color: color,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ───────────────────────────── Chips / tags / avatar ───────────────────────────── */

enum UniTagKind { neutral, primary, sun, coral, sage, outline, solidPrimary, solidSun }

class UniTag extends StatelessWidget {
  final String label;
  final UniTagKind kind;
  final double fontSize;
  const UniTag(this.label, {super.key, this.kind = UniTagKind.neutral, this.fontSize = 12});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = c.surface2;
    Color fg = c.ink2;
    Border? border;
    switch (kind) {
      case UniTagKind.neutral:
        break;
      case UniTagKind.primary:
        bg = c.primarySoft;
        fg = c.primarySoftInk;
      case UniTagKind.sun:
        bg = c.sunSoft;
        fg = c.sunSoftInk;
      case UniTagKind.coral:
        bg = c.coralSoft;
        fg = c.coralInk;
      case UniTagKind.sage:
        bg = c.sageSoft;
        fg = c.sageInk;
      case UniTagKind.outline:
        bg = Colors.transparent;
        border = Border.all(color: c.lineStrong);
      case UniTagKind.solidPrimary:
        bg = c.primary;
        fg = c.primaryInk;
      case UniTagKind.solidSun:
        bg = c.sun;
        fg = c.sunInk;
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        border: border,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: uiSans(size: fontSize, weight: FontWeight.w600, color: fg, height: 1.4),
      ),
    );
  }
}

class FilterPill extends StatelessWidget {
  final String label;
  final String? icon;
  final bool active;
  final bool sun;
  final bool selectable;
  final VoidCallback? onTap;
  const FilterPill(
    this.label, {
    super.key,
    this.icon,
    this.active = false,
    this.sun = false,
    this.selectable = false,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = active ? (sun ? c.sun : (selectable ? c.primarySoft : c.primary)) : c.surface;
    final fg = active ? (sun ? c.sunInk : (selectable ? c.primarySoftInk : c.primaryInk)) : c.ink2;
    final borderColor = active ? (sun ? c.sun : c.primary) : c.line;
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          // CSS 的 1px border 会多占 2px；Flutter 的 border 不改变布局，所以水平内边距多 1px 来对齐宽度。
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 17, color: fg),
                const SizedBox(width: 5),
              ],
              Text(label, style: uiSans(size: 13, weight: FontWeight.w600, color: fg, height: 1.35)),
            ],
          ),
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  final String label;
  final String tone;
  final double size;
  final String? imageUrl;
  const Avatar(this.label, {super.key, this.tone = 'cobalt', this.size = 44, this.imageUrl});

  static (Color, Color) _colors(String tone) {
    switch (tone) {
      case 'sun':
        return (const Color(0xFFFFD34E), const Color(0xFF17223B));
      case 'coral':
        return (const Color(0xFFB64F35), const Color(0xFFFFF9ED));
      case 'sage':
        return (const Color(0xFF2F7D63), const Color(0xFFFFF9ED));
      case 'indigo':
        return (const Color(0xFF5D59C9), const Color(0xFFFFF9ED));
      case 'teal':
        return (const Color(0xFF1E7D8B), const Color(0xFFFFF9ED));
      case 'rose':
        return (const Color(0xFFA64A62), const Color(0xFFFFF9ED));
      case 'warm':
        return (const Color(0xFFB65139), const Color(0xFFFFF9EA));
      default:
        return (const Color(0xFF2348D8), const Color(0xFFFFFFFF));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors(tone);
    final fs = size >= 76
        ? 28.0
        : size >= 64
            ? 20.0
            : size >= 44
                ? 16.0
                : size >= 34
                    ? 13.0
                    : 12.0;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
      ),
      child: Text(
        label,
        style: uiSans(size: fs, weight: FontWeight.w700, color: fg, height: 1.0),
      ),
    );
    final resolved = AppConfig.resolveMediaUrl(imageUrl);
    if (resolved.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        resolved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/* ───────────────────────────── Cards / sections ───────────────────────────── */

class UniCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;
  final EdgeInsetsGeometry? margin;
  final bool flat;
  const UniCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 24,
    this.color,
    this.margin,
    this.flat = false,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.line),
        boxShadow: flat ? null : c.shadowSm,
      ),
      child: child,
    );
  }
}

class PaperCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool tape;
  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.tape = false,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.note,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
        boxShadow: c.shadowMd,
      ),
      child: child,
    );
    if (!tape) return card;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        card,
        Positioned(top: -9, child: TapeStrip()),
      ],
    );
  }
}

class TapeStrip extends StatelessWidget {
  final double width;
  const TapeStrip({super.key, this.width = 56});
  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.06,
      child: Container(
        width: width,
        height: 16,
        decoration: BoxDecoration(
          color: context.c.tape,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const SectionTitle(
    this.title, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.only(top: 22, bottom: 10),
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(width: 7, height: 7, color: c.coral),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: uiSans(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.4, letterSpacing: -0.18),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class NoticeBox extends StatelessWidget {
  final Widget child;
  final String? icon;
  final UniTagKind kind;
  final EdgeInsetsGeometry padding;
  const NoticeBox({
    super.key,
    required this.child,
    this.icon,
    this.kind = UniTagKind.sun,
    this.padding = const EdgeInsets.all(12),
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = c.sunSoft;
    Color fg = c.ink2;
    switch (kind) {
      case UniTagKind.primary:
        bg = c.primarySoft;
        fg = c.primarySoftInk;
      case UniTagKind.coral:
        bg = c.coralSoft;
        fg = c.coralInk;
      case UniTagKind.sage:
        bg = c.sageSoft;
        fg = c.sageInk;
      default:
        break;
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Padding(padding: const EdgeInsets.only(top: 2), child: AppIcon(icon!, size: 20, color: fg)),
            const SizedBox(width: 10),
          ],
          Expanded(child: DefaultTextStyle(style: uiSans(size: 13, color: fg, height: 1.65), child: child)),
        ],
      ),
    );
  }
}

class InfoTile extends StatelessWidget {
  final String icon;
  final String? label;
  final Color? color;
  const InfoTile(this.icon, {super.key, this.label, this.color});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? c.surface2,
        borderRadius: BorderRadius.circular(13),
      ),
      child: label == null
          ? AppIcon(icon, size: 21, color: c.ink2)
          : Text(label!, style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink2, height: 1)),
    );
  }
}

/* ───────────────────────────── Form controls ───────────────────────────── */

class FieldLabel extends StatelessWidget {
  final String label;
  final String? hint;
  const FieldLabel(this.label, {super.key, this.hint});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: label,
            style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45),
          ),
          if (hint != null)
            TextSpan(
              text: '  $hint',
              style: uiSans(size: 12, weight: FontWeight.w400, color: c.muted, height: 1.5),
            ),
        ],
      ),
    );
  }
}

class UniTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final int maxLines;
  final int minLines;
  final bool obscureText;
  final String? prefixIcon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final int? maxLength;
  final bool enabled;
  final bool expands;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  const UniTextField({
    super.key,
    this.controller,
    required this.hint,
    this.maxLines = 1,
    this.minLines = 1,
    this.obscureText = false,
    this.prefixIcon,
    this.suffix,
    this.onChanged,
    this.keyboardType,
    this.maxLength,
    this.enabled = true,
    this.expands = false,
    this.textInputAction,
    this.focusNode,
    this.borderRadius = 16,
    this.contentPadding,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      maxLines: expands ? null : (obscureText ? 1 : maxLines),
      minLines: expands ? null : (obscureText ? 1 : minLines),
      expands: expands,
      textAlign: textAlign,
      textAlignVertical: expands ? TextAlignVertical.top : null,
      obscureText: obscureText,
      onChanged: onChanged,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      textInputAction: textInputAction,
      style: uiSans(size: 15, color: c.ink, height: 1.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: uiSans(size: 13, weight: FontWeight.w400, color: c.placeholder, height: 1.5),
        counterText: '',
        contentPadding: contentPadding ??
            EdgeInsets.symmetric(
              horizontal: borderRadius >= 24 ? 16 : 14,
              vertical: borderRadius >= 24 ? 10 : 12,
            ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: c.lineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
        prefixIcon: prefixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 14, right: 8),
                child: AppIcon(prefixIcon!, size: 20, color: c.muted),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 20),
        suffixIcon: suffix,
      ),
    );
  }
}

/// 连续弹出日期与时间选择器，合并返回本地 DateTime；取消任一步则返回 null。
Future<DateTime?> pickUniDateTime(
  BuildContext context, {
  DateTime? initialDateTime,
  required DateTime firstDate,
  required DateTime lastDate,
  TimeOfDay defaultTime = const TimeOfDay(hour: 9, minute: 0),
}) async {
  final base = initialDateTime ?? DateTime.now();
  final clampedInitial = base.isBefore(firstDate)
      ? firstDate
      : (base.isAfter(lastDate) ? lastDate : base);
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: clampedInitial,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (pickedDate == null || !context.mounted) return null;

  final initialTime = initialDateTime != null
      ? TimeOfDay(hour: initialDateTime.hour, minute: initialDateTime.minute)
      : defaultTime;
  final pickedTime = await showTimePicker(
    context: context,
    initialTime: initialTime,
  );
  if (pickedTime == null || !context.mounted) return null;

  return DateTime(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    pickedTime.hour,
    pickedTime.minute,
  );
}

/// 仅弹出日期选择器（不弹时间选择器），返回本地日期 DateTime(y, m, d)。
Future<DateTime?> pickUniDate(
  BuildContext context, {
  DateTime? initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  final base = initialDate ?? DateTime.now();
  final clampedInitial = base.isBefore(firstDate)
      ? firstDate
      : (base.isAfter(lastDate) ? lastDate : base);
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: clampedInitial,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (pickedDate == null || !context.mounted) return null;
  return DateTime(pickedDate.year, pickedDate.month, pickedDate.day);
}

/// 只读日期/日期时间选择框：点击整块区域触发选择器，不弹出软键盘，支持一键清除。
class UniDateTimePickerField extends StatelessWidget {
  final DateTime? value;
  final String hint;
  final bool dateOnly;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const UniDateTimePickerField({
    super.key,
    required this.value,
    this.hint = '请选择日期时间',
    this.dateOnly = false,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final hasValue = value != null;
    final displayText = dateOnly ? formatDateYmd(value) : formatDateTimeYmdHm(value);
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.fromLTRB(14, 10, hasValue && onClear != null ? 6 : 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.lineStrong),
          ),
          child: Row(
            children: [
              AppIcon(
                'calendar-outline',
                size: 18,
                color: hasValue ? c.ink2 : c.placeholder,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  hasValue ? displayText : hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hasValue
                      ? uiSans(size: 15, weight: FontWeight.w400, color: c.ink, height: 1.5)
                      : uiSans(size: 13, weight: FontWeight.w400, color: c.placeholder, height: 1.5),
                ),
              ),
              if (hasValue && onClear != null)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: AppIcon('x-outline', size: 17, color: c.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<int>? counts;
  final List<bool>? unreadDots;
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.counts,
    this.unreadDots,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: i == selected ? c.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == selected ? c.shadowSm : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uiSans(
                            size: 14,
                            weight: i == selected ? FontWeight.w700 : FontWeight.w600,
                            color: i == selected ? c.ink : c.muted,
                            height: 1.35,
                          ),
                        ),
                      ),
                      if (counts != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${counts![i]}',
                          style: uiSans(
                            size: 12,
                            weight: FontWeight.w600,
                            color: i == selected ? c.primarySoftInk : c.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (unreadDots != null && unreadDots![i]) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(color: c.coral, shape: BoxShape.circle),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ───────────────────────────── List cards ───────────────────────────── */

class UniListCard extends StatelessWidget {
  final List<Widget> children;
  const UniListCard({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class UniListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? meta;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double minHeight;
  final Color? titleColor;
  const UniListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.meta,
    this.trailing,
    this.onTap,
    this.minHeight = 64,
    this.titleColor,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 16, weight: FontWeight.w600, color: titleColor ?? c.ink, height: 1.45)),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, color: c.muted, height: 1.5)),
                        ),
                    ],
                  ),
                ),
                if (meta != null) ...[
                  const SizedBox(width: 8),
                  Text(meta!, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                if (trailing == null && meta == null && onTap != null)
                  AppIcon('chevron-right-outline', size: 20, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ───────────────────────────── Sheets ───────────────────────────── */

Future<void> showUniSheet(BuildContext context, Widget child) {
  final c = context.c;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: c.scrim,
    builder: (ctx) {
      final h = MediaQuery.sizeOf(ctx).height;
      final c2 = ctx.c;
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: h * 0.88),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.paddingOf(ctx).bottom),
            decoration: BoxDecoration(
              color: c2.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: c2.shadowMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c2.lineStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  fit: FlexFit.loose,
                  child: SingleChildScrollView(child: child),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class UniSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onClose;
  const UniSheetHeader({super.key, required this.title, this.subtitle, this.onClose});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: uiSerif(
                    size: 20,
                    weight: FontWeight.w800,
                    color: c.ink,
                    height: 1.35,
                    letterSpacing: -0.4,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(subtitle!, style: uiSans(size: 13, color: c.muted, height: 1.65)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconCircleButton(
            'x-outline',
            background: c.surface2,
            borderColor: Colors.transparent,
            onTap: onClose ?? () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────────────── Utility ───────────────────────────── */

void showUniToast(BuildContext context, String text) {
  final c = context.c;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 112),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Text(
        text,
        textAlign: TextAlign.center,
        style: uiSans(size: 13, weight: FontWeight.w600, color: c.surface, height: 1.5),
      ),
      duration: const Duration(milliseconds: 1900),
    ),
  );
}

void showFriendRequestSheet(
  BuildContext context,
  String name, {
  String? hint,
  VoidCallback? onSent,
  required Future<bool> Function(String message) onSubmit,
}) {
  showUniSheet(
    context,
    _FriendRequestSheet(
      name: name,
      hint: hint,
      onSent: onSent,
      onSubmit: onSubmit,
    ),
  );
}

class _FriendRequestSheet extends StatefulWidget {
  final String name;
  final String? hint;
  final VoidCallback? onSent;
  final Future<bool> Function(String message) onSubmit;

  const _FriendRequestSheet({
    required this.name,
    this.hint,
    this.onSent,
    required this.onSubmit,
  });

  @override
  State<_FriendRequestSheet> createState() => _FriendRequestSheetState();
}

class _FriendRequestSheetState extends State<_FriendRequestSheet> {
  late final TextEditingController _ctrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final ok = await widget.onSubmit(_ctrl.text.trim());
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      widget.onSent?.call();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UniSheetHeader(
          title: '和 ${widget.name} 打个招呼',
          onClose: () => Navigator.of(context).pop(),
        ),
        const FieldLabel('验证语'),
        const SizedBox(height: 7),
        UniTextField(
          controller: _ctrl,
          hint: widget.hint ?? '比如：我也在学摄影，周日想一起去运河边走走。',
          maxLines: 4,
          maxLength: 100,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: UniButton(
                '再想想',
                kind: UniButtonKind.secondary,
                disabled: _submitting,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniButton(
                _submitting ? '发送中…' : '发送申请',
                disabled: _submitting,
                onTap: _handleSubmit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class UniLogo extends StatelessWidget {
  final double size;
  const UniLogo({super.key, this.size = 36});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _UniLogoPainter());
  }
}

class _UniLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final bg = Paint()..color = const Color(0xFF17223B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 5 / 16)),
      bg,
    );
    final stroke = Paint()
      ..color = const Color(0xFFF8F4EA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 3 / 32
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s * 10 / 32, s * 9.5 / 32)
      ..lineTo(s * 10 / 32, s * 17 / 32)
      ..cubicTo(s * 10 / 32, s * 21.2 / 32, s * 12.5 / 32, s * 23.3 / 32, s * 16 / 32, s * 23.3 / 32)
      ..cubicTo(s * 19.5 / 32, s * 23.3 / 32, s * 22 / 32, s * 21.2 / 32, s * 22 / 32, s * 17 / 32)
      ..lineTo(s * 22 / 32, s * 9.5 / 32);
    canvas.drawPath(path, stroke);
    canvas.drawCircle(
      Offset(s * 23.4 / 32, s * 9.4 / 32),
      s * 2.6 / 32,
      Paint()..color = const Color(0xFFFFD34E),
    );
  }

  @override
  bool shouldRepaint(covariant _UniLogoPainter oldDelegate) => false;
}

String relativeTimeNow() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}

double clamp01(double v) => math.min(1, math.max(0, v));
