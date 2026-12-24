import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../state/admin_store.dart';
import '../theme.dart';

const Color kSideBg = Color(0xFF111D34);
const Color kSideBg2 = Color(0xFF0C1629);
const Color kSideInk = Color(0xFFF8F3E8);
const Color kSideMuted = Color(0xFFA5B1C8);
const Color kSideLine = Color(0x17FFFFFF);
const Color kSideNote = Color(0x0EFFFFFF);
const Color kSideKicker = Color(0xFF7F8DA7);
const Color kRowHover = Color(0x1AFFD34E);

class AdminIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const AdminIcon(this.name, {super.key, this.size = 19, this.color});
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

/* ───────────────────────────── Logo ───────────────────────────── */

class AdminLogo extends StatelessWidget {
  final double size;
  const AdminLogo({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _AdminLogoPainter());
}

class _AdminLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 10 / 32)),
      Paint()..color = const Color(0xFF17223B),
    );
    final stroke = Paint()
      ..color = const Color(0xFFF8F4EA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 3 / 32
      ..strokeCap = StrokeCap.round;
    final p = Path()
      ..moveTo(s * 10 / 32, s * 9.5 / 32)
      ..lineTo(s * 10 / 32, s * 17 / 32)
      ..cubicTo(s * 10 / 32, s * 21.2 / 32, s * 12.5 / 32, s * 23.3 / 32, s * 16 / 32, s * 23.3 / 32)
      ..cubicTo(s * 19.5 / 32, s * 23.3 / 32, s * 22 / 32, s * 21.2 / 32, s * 22 / 32, s * 17 / 32)
      ..lineTo(s * 22 / 32, s * 9.5 / 32);
    canvas.drawPath(p, stroke);
    canvas.drawCircle(Offset(s * 23.4 / 32, s * 9.4 / 32), s * 2.6 / 32, Paint()..color = const Color(0xFFFFD34E));
  }

  @override
  bool shouldRepaint(covariant _AdminLogoPainter oldDelegate) => false;
}

/* ───────────────────────────── Buttons / tags ───────────────────────────── */

enum AdminButtonKind { primary, secondary, soft, danger, dangerSoft, ghost, link }

class AdminButton extends StatelessWidget {
  final String label;
  final String? icon;
  final AdminButtonKind kind;
  final VoidCallback? onTap;
  final bool small;
  final bool block;
  final bool disabled;
  final double? height;
  const AdminButton(
    this.label, {
    super.key,
    this.icon,
    this.kind = AdminButtonKind.primary,
    this.onTap,
    this.small = false,
    this.block = false,
    this.disabled = false,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = Colors.transparent;
    Color fg = c.ink2;
    Border? border;
    List<BoxShadow>? shadow;
    switch (kind) {
      case AdminButtonKind.primary:
        bg = c.primary;
        fg = c.primaryInk;
        shadow = [BoxShadow(color: c.primary.withValues(alpha: 0.19), blurRadius: 15, offset: const Offset(0, 7))];
      case AdminButtonKind.secondary:
        bg = c.surface;
        fg = c.ink2;
        border = Border.all(color: c.lineStrong);
      case AdminButtonKind.soft:
        bg = c.primarySoft;
        fg = c.primarySoftInk;
      case AdminButtonKind.danger:
        bg = c.danger;
        fg = const Color(0xFFFFFAF0);
      case AdminButtonKind.dangerSoft:
        bg = c.dangerSoft;
        fg = c.danger;
      case AdminButtonKind.ghost:
        fg = c.muted;
      case AdminButtonKind.link:
        fg = c.primarySoftInk;
    }
    final h = height ?? (small ? 32.0 : kind == AdminButtonKind.link ? 30.0 : 38.0);
    final button = Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(small ? 8 : 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(small ? 8 : 10),
          onTap: disabled ? null : onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: h),
            padding: EdgeInsets.symmetric(horizontal: small ? 10 : kind == AdminButtonKind.link ? 3 : 14),
            decoration: BoxDecoration(
              color: bg,
              border: border,
              borderRadius: BorderRadius.circular(small ? 8 : 10),
              boxShadow: shadow,
            ),
            child: Row(
              mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  AdminIcon(icon!, size: small ? 15 : 17, color: fg),
                  SizedBox(width: small ? 4 : 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uiSans(size: small ? 12 : 13, weight: FontWeight.w600, color: fg, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return block ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class AdminTagChip extends StatelessWidget {
  final String label;
  final String tone;
  const AdminTagChip(this.label, {super.key, this.tone = 'neutral'});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = c.surface2;
    Color fg = c.ink2;
    if (tone == 'blue') {
      bg = c.primarySoft;
      fg = c.primarySoftInk;
    } else if (tone == 'sun') {
      bg = c.sunSoft;
      fg = c.sunSoftInk;
    } else if (tone == 'sage') {
      bg = c.sageSoft;
      fg = c.sageInk;
    } else if (tone == 'coral') {
      bg = c.coralSoft;
      fg = const Color(0xFF6A2B1C);
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 25),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Text(label, style: uiSans(size: 12, weight: FontWeight.w500, color: fg, height: 1.4)),
    );
  }
}

class AdminStatusPill extends StatelessWidget {
  final String label;
  final String tone;
  const AdminStatusPill(this.label, {super.key, this.tone = 'neutral'});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = c.surface2;
    Color fg = c.ink2;
    if (tone == 'ok') {
      bg = c.sageSoft;
      fg = c.sageInk;
    } else if (tone == 'warn') {
      bg = c.sunSoft;
      fg = c.sunSoftInk;
    } else if (tone == 'bad') {
      bg = c.dangerSoft;
      fg = c.danger;
    } else if (tone == 'blue') {
      bg = c.primarySoft;
      fg = c.primarySoftInk;
    } else if (tone == 'neutral') {
      fg = c.muted;
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg.withValues(alpha: 0.75), shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: uiSans(size: 12, weight: FontWeight.w700, color: fg, height: 1.4)),
        ],
      ),
    );
  }
}

class AdminAvatar extends StatelessWidget {
  final String label;
  final String tone;
  final double size;
  const AdminAvatar(this.label, {super.key, this.tone = 'sun', this.size = 31});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color bg = c.sun;
    Color fg = c.sunInk;
    if (tone == 'coral') {
      bg = c.coralSoft;
      fg = const Color(0xFF6A2B1C);
    } else if (tone == 'sage') {
      bg = c.sageSoft;
      fg = c.sageInk;
    } else if (tone == 'blue') {
      bg = c.primarySoft;
      fg = c.primarySoftInk;
    } else if (tone == 'teal') {
      bg = const Color(0xFFD8ECE6);
      fg = const Color(0xFF245B50);
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(label, style: uiSans(size: 12, weight: FontWeight.w700, color: fg, height: 1)),
    );
  }
}

/* ───────────────────────────── Shell ───────────────────────────── */

class AdminSidebar extends StatelessWidget {
  final String active;
  const AdminSidebar({super.key, required this.active});

  static const _nav = [
    ('/', '概览', 'layout-grid-outline'),
    ('/reports', '举报管理', 'flag-outline'),
    ('/users', '用户管理', 'users-outline'),
    ('/posts', '动态管理', 'photo-outline'),
    ('/teams', '队伍管理', 'compass-outline'),
    ('/tags', '标签管理', ''),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adminStore,
      builder: (context, _) {
        final adminName = adminStore.currentAdmin?.nickname ?? '管理员';
        final adminInitial = adminName.isEmpty ? '管' : adminName.substring(0, 1);
        final pendingCount = adminStore.pendingReportCount;
        return Container(
      width: 236,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kSideBg, kSideBg2]),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(17, 52, 17, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height - 72),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(7, 0, 7, 12),
                  child: Row(
                    children: [
                      const AdminLogo(size: 40),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('UniLink', style: uiSans(size: 18, weight: FontWeight.w800, color: kSideInk, height: 1.2, letterSpacing: -0.45)),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text('日光会客厅 · 管理后台', style: uiSans(size: 12, weight: FontWeight.w500, color: kSideMuted, height: 1.4, letterSpacing: 0.96)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 0, 11, 9),
                  child: Text('照看会客厅', style: uiSans(size: 12, weight: FontWeight.w700, color: kSideKicker, height: 1.5, letterSpacing: 1.56)),
                ),
                for (final item in _nav) ...[
                  _navItem(context, item.$1, item.$2, item.$3, pendingCount),
                  const SizedBox(height: 4),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 13),
                        padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
                        decoration: BoxDecoration(
                          color: kSideNote,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: kSideLine),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('值班便签', style: uiSans(size: 12, weight: FontWeight.w700, color: const Color(0xFF8E9BB3), height: 1.5, letterSpacing: 1.44)),
                            const SizedBox(height: 5),
                            Text('慢慢处理，也是在照看会客厅。', style: uiSerif(size: 16, weight: FontWeight.w600, color: kSideInk, height: 1.55, letterSpacing: -0.16)),
                            const SizedBox(height: 3),
                            Text('今天也请留意每一条求助。', style: uiSans(size: 12, color: kSideMuted, height: 1.6)),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 33,
                            height: 33,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: Color(0xFFFFD34E), shape: BoxShape.circle),
                            child: Text(adminInitial, style: uiSans(size: 13, weight: FontWeight.w800, color: const Color(0xFF17223B), height: 1)),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(adminName, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, weight: FontWeight.w600, color: kSideInk, height: 1.45)),
                                const SizedBox(height: 1),
                                Text('平台管理员', style: uiSans(size: 12, color: kSideMuted, height: 1.45)),
                              ],
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () async {
                              await adminStore.logout();
                              if (context.mounted) {
                                Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
                              }
                            },
                            child: SizedBox(
                              width: 33,
                              height: 33,
                              child: Center(child: AdminIcon('logout-outline', size: 18, color: kSideMuted)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _navItem(BuildContext context, String route, String label, String icon, int pendingCount) {
    final c = context.c;
    final isOn = active == route;
    final fg = isOn ? const Color(0xFFFFFAF0) : kSideMuted;
    Widget leading;
    if (route == '/tags') {
      leading = SizedBox(
        width: 19,
        height: 19,
        child: Center(
          child: Text('#', style: uiSerif(size: 18, weight: FontWeight.w800, color: isOn ? fg : kSideMuted, height: 1)),
        ),
      );
    } else {
      leading = AdminIcon(icon, size: 19, color: fg);
    }
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (!isOn) navigateAdmin(context, route);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isOn ? c.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isOn ? [BoxShadow(color: c.primary.withValues(alpha: 0.32), blurRadius: 22, offset: const Offset(0, 9))] : null,
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: uiSans(size: 13, weight: isOn ? FontWeight.w600 : FontWeight.w500, color: fg, height: 1.4),
                ),
              ),
              if (route == '/reports' && pendingCount > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isOn ? c.sun : c.coral,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('$pendingCount', style: uiSans(size: 12, weight: FontWeight.w800, color: isOn ? c.sunInk : const Color(0xFF2C120C), height: 1)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminTopbar extends StatelessWidget {
  final String crumb;
  const AdminTopbar({super.key, required this.crumb});
  static const _weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final now = DateTime.now();
    final dateLabel = '${now.year} 年 ${now.month} 月 ${now.day} 日 · ${_weekdays[now.weekday - 1]}';
    return Container(
      height: 73,
      padding: const EdgeInsets.symmetric(horizontal: 34),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(
        children: [
          Text('管理后台', style: uiSans(size: 12, color: c.muted, height: 1.5)),
          const SizedBox(width: 7),
          const AdminIcon('chevron-right-outline', size: 14, color: Color(0xFFB2AA9B)),
          const SizedBox(width: 7),
          Text(crumb, style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
          const Spacer(),
          Text(dateLabel, style: uiSans(size: 12, color: c.muted, height: 1.5)),
          const SizedBox(width: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: c.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: c.sage, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('已连接', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdminShellScope extends InheritedWidget {
  final String activeRoute;
  final ValueChanged<String> onNavigate;
  const AdminShellScope({
    super.key,
    required this.activeRoute,
    required this.onNavigate,
    required super.child,
  });

  static AdminShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminShellScope>();

  @override
  bool updateShouldNotify(AdminShellScope oldWidget) =>
      oldWidget.activeRoute != activeRoute;
}

void navigateAdmin(BuildContext context, String route) {
  final scope = AdminShellScope.maybeOf(context);
  if (scope != null) {
    scope.onNavigate(route);
    return;
  }
  Navigator.of(context).pushReplacementNamed(route);
}

class AdminWorkspace extends StatefulWidget {
  final String initialRoute;
  final Map<String, (String crumb, WidgetBuilder builder)> pages;
  const AdminWorkspace({
    super.key,
    required this.initialRoute,
    required this.pages,
  });

  @override
  State<AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<AdminWorkspace> {
  late String _route;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _route = widget.pages.containsKey(widget.initialRoute) ? widget.initialRoute : '/';
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _navigate(String next) {
    if (next == _route || !widget.pages.containsKey(next)) return;
    setState(() => _route = next);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final page = widget.pages[_route] ?? widget.pages['/']!;
    return AdminShellScope(
      activeRoute: _route,
      onNavigate: _navigate,
      child: Scaffold(
        backgroundColor: c.bg,
        body: Row(
          children: [
            AdminSidebar(active: _route),
            Expanded(
              child: Column(
                children: [
                  AdminTopbar(crumb: page.$1),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(34, 26, 34, 42),
                      child: KeyedSubtree(
                        key: ValueKey(_route),
                        child: page.$2(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminShell extends StatelessWidget {
  final String active;
  final String crumb;
  final Widget child;
  const AdminShell({super.key, required this.active, required this.crumb, required this.child});
  @override
  Widget build(BuildContext context) {
    if (AdminShellScope.maybeOf(context) != null) {
      return child;
    }
    final c = context.c;
    return Scaffold(
      backgroundColor: c.bg,
      body: Row(
        children: [
          AdminSidebar(active: active),
          Expanded(
            child: Column(
              children: [
                AdminTopbar(crumb: crumb),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(34, 26, 34, 42),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────────────── Page-level shared ───────────────────────────── */

class AdminPageHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String sub;
  final Widget? actions;
  const AdminPageHead({super.key, required this.eyebrow, required this.title, required this.sub, this.actions});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 21),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: uiSans(size: 12, weight: FontWeight.w800, color: c.primarySoftInk, height: 1.5, letterSpacing: 1.56)),
                const SizedBox(height: 7),
                Text(title, style: uiSerif(size: 32, weight: FontWeight.w900, color: c.ink, height: 1.25, letterSpacing: -1.12)),
                const SizedBox(height: 7),
                Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.65)),
              ],
            ),
          ),
          const SizedBox(width: 24),
          if (actions != null) Padding(padding: const EdgeInsets.only(bottom: 2), child: actions!),
        ],
      ),
    );
  }
}

class AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  const AdminSearchField({super.key, required this.controller, required this.hint, this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 250,
      height: 38,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: uiSans(size: 13, color: c.ink, height: 1.5),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: uiSans(size: 13, color: const Color(0xFFA5A292), height: 1.5),
          filled: true,
          fillColor: c.surface,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 11, right: 6),
            child: AdminIcon('search-outline', size: 17, color: c.muted),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 17),
          contentPadding: const EdgeInsets.only(left: 0, right: 12),
          isDense: true,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.lineStrong)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.primary)),
        ),
      ),
    );
  }
}

class AdminFilterTabs extends StatelessWidget {
  final List<(String, int)> tabs;
  final int selected;
  final ValueChanged<int> onChanged;
  const AdminFilterTabs({super.key, required this.tabs, required this.selected, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 3),
              child: Material(
                color: i == selected ? c.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => onChanged(i),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 32),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: i == selected ? [BoxShadow(color: const Color(0x141F2848), blurRadius: 10, offset: const Offset(0, 3))] : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tabs[i].$1,
                          style: uiSans(size: 12, weight: FontWeight.w600, color: i == selected ? c.ink : c.muted, height: 1.4),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          constraints: const BoxConstraints(minWidth: 19),
                          height: 19,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == selected ? c.sunSoft : const Color(0x1A5F6778),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${tabs[i].$2}',
                            style: uiSans(size: 12, weight: FontWeight.w700, color: i == selected ? c.sunSoftInk : c.muted, height: 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const AdminPanel({super.key, required this.child, this.padding});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: double.infinity,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      child: child,
    );
  }
}

/* ───────────────────────────── Table ───────────────────────────── */

class AdminCol {
  final String label;
  final double? width;
  final int flex;
  final bool right;
  const AdminCol(this.label, {this.width, this.flex = 0, this.right = false});
}

class AdminTable extends StatelessWidget {
  final List<AdminCol> columns;
  final List<List<Widget>> rows;
  final Widget? empty;
  const AdminTable({super.key, required this.columns, required this.rows, this.empty});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (rows.isEmpty) {
      return empty ?? const SizedBox.shrink();
    }
    Widget cell(int i, Widget child) {
      final col = columns[i];
      final p = EdgeInsets.fromLTRB(i == 0 ? 20 : 14, 12, i == columns.length - 1 ? 20 : 14, 12);
      final content = Padding(
        padding: p,
        child: Align(alignment: col.right ? Alignment.centerRight : Alignment.centerLeft, child: child),
      );
      return col.width != null ? SizedBox(width: col.width, child: content) : Expanded(flex: col.flex == 0 ? 1 : col.flex, child: content);
    }
    Widget headCell(int i) {
      final col = columns[i];
      final p = EdgeInsets.fromLTRB(i == 0 ? 20 : 14, 10, i == columns.length - 1 ? 20 : 14, 10);
      final content = Container(
        color: c.surface2,
        padding: p,
        child: Align(
          alignment: col.right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            col.label,
            style: uiSans(size: 12, weight: FontWeight.w700, color: c.muted, height: 1.55, letterSpacing: 0.48),
          ),
        ),
      );
      return col.width != null ? SizedBox(width: col.width, child: content) : Expanded(flex: col.flex == 0 ? 1 : col.flex, child: content);
    }
    return LayoutBuilder(builder: (context, constraints) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line), bottom: BorderSide(color: c.line)),
            ),
            child: Row(children: [for (var i = 0; i < columns.length; i++) headCell(i)]),
          ),
          for (var r = 0; r < rows.length; r++) ...[
            Container(
              decoration: r == rows.length - 1 ? null : BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [for (var i = 0; i < columns.length; i++) cell(i, rows[r][i])]),
            ),
          ],
        ],
      );
    });
  }
}

class AdminTableFoot extends StatelessWidget {
  final Widget left;
  final Widget right;
  const AdminTableFoot({super.key, required this.left, required this.right});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      child: Row(
        children: [
          Expanded(child: DefaultTextStyle(style: uiSans(size: 12, color: c.muted, height: 1.5), child: left)),
          const SizedBox(width: 16),
          DefaultTextStyle(style: uiSans(size: 12, color: c.muted, height: 1.5), child: right),
        ],
      ),
    );
  }
}

/* ───────────────────────────── Dialog helpers ───────────────────────────── */

Future<T?> showAdminDialog<T>(BuildContext context, {required Widget child, double width = 560}) {
  return showDialog<T>(
    context: context,
    barrierColor: const Color(0x8C080F21),
    builder: (ctx) {
      final c = ctx.c;
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: MediaQuery.sizeOf(ctx).height - 72),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [BoxShadow(color: Color(0x52080F21), blurRadius: 80, offset: Offset(0, 28))],
            ),
            child: SingleChildScrollView(child: child),
          ),
        ),
      );
    },
  );
}

class AdminDialogHead extends StatelessWidget {
  final String eyebrow, title, sub;
  final VoidCallback onClose;
  const AdminDialogHead({super.key, required this.eyebrow, required this.title, required this.sub, required this.onClose});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: uiSans(size: 12, weight: FontWeight.w800, color: c.primarySoftInk, height: 1.5, letterSpacing: 1.32)),
                const SizedBox(height: 6),
                Text(title, style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.35, letterSpacing: -0.55)),
                const SizedBox(height: 5),
                Text(sub, style: uiSans(size: 12, color: c.muted, height: 1.6)),
              ],
            ),
          ),
          const SizedBox(width: 18),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onClose,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
              child: AdminIcon('x-outline', size: 19, color: c.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> showAdminConfirm(
  BuildContext context, {
  required String eyebrow,
  required String title,
  required String sub,
  required String confirmLabel,
  AdminButtonKind confirmKind = AdminButtonKind.danger,
}) async {
  final result = await showAdminDialog<bool>(
    context,
    child: Builder(builder: (ctx) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AdminDialogHead(eyebrow: eyebrow, title: title, sub: sub, onClose: () => Navigator.of(ctx).pop(false)),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AdminButton('先不处理', kind: AdminButtonKind.secondary, height: 40, onTap: () => Navigator.of(ctx).pop(false)),
                const SizedBox(width: 9),
                AdminButton(confirmLabel, kind: confirmKind, height: 40, onTap: () => Navigator.of(ctx).pop(true)),
              ],
            ),
          ),
        ],
      );
    }),
  );
  return result ?? false;
}

void showAdminToast(BuildContext context, String message) {
  final c = context.c;
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      right: 26,
      bottom: 26,
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: c.ink,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Color(0x40080F21), blurRadius: 36, offset: Offset(0, 14))],
          ),
          child: Text(message, style: uiSans(size: 13, weight: FontWeight.w500, color: c.surface, height: 1.55)),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Timer(const Duration(milliseconds: 1900), () => entry.remove());
}

/// 由 3 个 14px 图标组成的适配小工具：页面内用的固定 1440 设计画幅。
Widget adminSpacer() => const SizedBox.shrink();
