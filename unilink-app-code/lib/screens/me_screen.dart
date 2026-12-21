import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../app_state.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'me',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeader(kicker: 'LIN YE · 中国美院', title: '我的会客厅'),
            _profileCard(context),
            const SizedBox(height: 14),
            _appearanceRow(context),
            SectionTitle(
              '我的日常',
              trailing: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).pushNamed('/plaza'),
                child: SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Text(
                        '去广场看看',
                        style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            UniListCard(
              children: [
                _row(context, 'pencil-outline', '我的动态', '8 条 · 最近更新在 2 小时前', '/my-posts'),
                _row(context, 'heart-outline', '我的点赞', '26 条动态 · 3 支队伍', '/my-likes'),
                _row(context, 'bookmark-outline', '我的收藏', '12 条动态 · 2 支队伍', '/my-favorites'),
                _row(context, 'users-outline', '我的队伍', '2 支队伍 · 1 支在招募', '/my-teams'),
              ],
            ),
            const SizedBox(height: 18),
            UniListCard(
              children: [
                _row(context, 'user-plus-outline', '好友与申请', '12 位好友 · 2 条新申请', '/friends'),
                _row(context, 'shield-check-outline', '黑名单', '保护你的会客厅边界', '/blacklist'),
                _row(context, 'settings-outline', '设置', '账号、安全与退出登录', '/settings'),
              ],
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Transform.rotate(
                angle: -1.1 * math.pi / 180,
                child: PaperCard(
                  tape: true,
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 15),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '不用把每个人都请进会客厅。\n聊得来，再慢慢认识。',
                          style: uiSerif(
                            size: 16,
                            weight: FontWeight.w700,
                            color: c.ink,
                            height: 1.65,
                            letterSpacing: -0.16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '—— 日光会客厅的小提醒',
                          style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String icon, String title, String sub, String route) {
    final c = context.c;
    return UniListRow(
      leading: SizedBox(width: 24, height: 28, child: AppIcon(icon, size: 20, color: c.muted)),
      title: title,
      subtitle: sub,
      minHeight: 68,
      onTap: () => Navigator.of(context).pushNamed(route),
    );
  }

  Widget _profileCard(BuildContext context) {
    final c = context.c;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.line),
        boxShadow: c.shadowMd,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -78,
            right: -54,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(color: c.sunSoft, shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 17, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Avatar('野', tone: 'sun', size: 76),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Text(
                                '林野',
                                style: uiSans(
                                  size: 24,
                                  weight: FontWeight.w700,
                                  color: c.ink,
                                  height: 1.3,
                                  letterSpacing: -0.48,
                                ),
                              ),
                              const UniTag('零基础友好', kind: UniTagKind.sun),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text('女 · 21 · 杭州', style: uiSans(size: 13, color: c.muted, height: 1.55)),
                          const SizedBox(height: 1),
                          Text('中国美院 · 大三', style: uiSans(size: 13, color: c.muted, height: 1.55)),
                        ],
                      ),
                    ),
                    IconCircleButton(
                      'pencil-outline',
                      background: c.surface,
                      borderColor: Colors.transparent,
                      onTap: () => Navigator.of(context).pushNamed('/edit-profile'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    '“今晚想沿西湖跑 5 公里，有人一起吗？”',
                    style: uiSans(size: 16, weight: FontWeight.w500, color: c.ink, height: 1.65),
                  ),
                ),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    UniTag('#夜跑', kind: UniTagKind.solidPrimary),
                    UniTag('#摄影'),
                    UniTag('#零基础友好', kind: UniTagKind.sun),
                  ],
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _stat(context, '12', '好友'),
                        VerticalDivider(width: 1, thickness: 1, color: c.line),
                        _stat(context, '3', '队伍'),
                        VerticalDivider(width: 1, thickness: 1, color: c.line),
                        _stat(context, '8', '动态'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String num, String label) {
    final c = context.c;
    return Expanded(
      child: Column(
        children: [
          Text(
            num,
            style: uiSans(
              size: 24,
              weight: FontWeight.w700,
              color: c.ink,
              height: 1.2,
              letterSpacing: -0.48,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: uiSans(size: 12, color: c.muted, height: 1.5)),
        ],
      ),
    );
  }

  Widget _appearanceRow(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      child: Row(
        children: [
          InfoTile('sun-outline', color: c.sunSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('会客厅的光线', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                const SizedBox(height: 1),
                Text('点右边，日光 / 夜色随时换。', style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: appThemeMode,
            builder: (context, mode, _) {
              final dark = mode == ThemeMode.dark;
              return IconCircleButton(
                dark ? 'sun-outline' : 'moon-outline',
                color: c.ink,
                onTap: toggleAppTheme,
              );
            },
          ),
        ],
      ),
    );
  }
}
