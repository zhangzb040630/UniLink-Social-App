import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app_state.dart';
import '../core/navigation/route_args.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/post/providers/post_providers.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});
  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> {
  int _friendCount = 0;
  int _pendingReqCount = 0;
  int _postCount = 0;
  int _teamCount = 0;
  int _likedPostCount = 0;
  int _likedTeamCount = 0;
  int _favPostCount = 0;
  int _favTeamCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSummary());
  }

  Future<void> _loadSummary() async {
    await ref.read(sessionProvider.notifier).refreshMe();
    try {
      final results = await Future.wait([
        ref.read(friendRepositoryProvider).listFriends(),
        ref.read(friendRepositoryProvider).listRequests(type: 'received', page: 1, pageSize: 50),
        ref.read(postRepositoryProvider).listMyPosts(page: 1, pageSize: 1),
        ref.read(teamRepositoryProvider).listMyTeams(role: 'created', page: 1, pageSize: 1),
        ref.read(teamRepositoryProvider).listMyTeams(role: 'joined', page: 1, pageSize: 1),
        ref.read(postRepositoryProvider).listLikedPosts(page: 1, pageSize: 1),
        ref.read(teamRepositoryProvider).listLikedTeams(page: 1, pageSize: 1),
        ref.read(postRepositoryProvider).listFavoritedPosts(page: 1, pageSize: 1),
        ref.read(teamRepositoryProvider).listFavoritedTeams(page: 1, pageSize: 1),
      ]);
      if (!mounted) return;
      final friends = results[0] as List;
      final reqPage = results[1] as dynamic;
      final myPosts = results[2] as dynamic;
      final createdTeams = results[3] as dynamic;
      final joinedTeams = results[4] as dynamic;
      final likedPosts = results[5] as dynamic;
      final likedTeams = results[6] as dynamic;
      final favPosts = results[7] as dynamic;
      final favTeams = results[8] as dynamic;

      final pending = (reqPage.list as List).where((e) => e.isPending == true).length;
      setState(() {
        _friendCount = friends.length;
        _pendingReqCount = pending;
        _postCount = myPosts.total as int;
        _teamCount = (createdTeams.total as int) + (joinedTeams.total as int);
        _likedPostCount = likedPosts.total as int;
        _likedTeamCount = likedTeams.total as int;
        _favPostCount = favPosts.total as int;
        _favTeamCount = favTeams.total as int;
      });
    } catch (_) {
      // 保留上次数据，避免网络瞬断清零。
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final user = ref.watch(sessionProvider).user;
    final profile = user?.profile;
    final kickerParts = <String>[
      if (user?.username != null && user!.username.isNotEmpty) user.username.toUpperCase(),
      if (profile?.school != null && profile!.school!.trim().isNotEmpty) profile.school!.trim(),
    ];
    final kicker = kickerParts.isEmpty ? 'MY COMMONS' : kickerParts.join(' · ');

    return MainScaffold(
      active: 'me',
      child: RefreshIndicator(
        onRefresh: _loadSummary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(kicker: kicker, title: '我的会客厅'),
              _profileCard(context, user),
              const SizedBox(height: 14),
              _appearanceRow(context),
              SectionTitle(
                '我的日常',
                trailing: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => switchMainTab(context, 'plaza'),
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
                  _row(context, 'pencil-outline', '我的动态', '$_postCount 条', '/my-posts'),
                  _row(context, 'heart-outline', '我的点赞', '$_likedPostCount 条动态 · $_likedTeamCount 支队伍', '/my-likes'),
                  _row(context, 'bookmark-outline', '我的收藏', '$_favPostCount 条动态 · $_favTeamCount 支队伍', '/my-favorites'),
                  _row(context, 'users-outline', '我的队伍', '$_teamCount 支参与或发起的队伍', '/my-teams'),
                ],
              ),
              const SizedBox(height: 18),
              UniListCard(
                children: [
                  _row(
                    context,
                    'user-plus-outline',
                    '好友与申请',
                    _pendingReqCount > 0 ? '$_friendCount 位好友 · $_pendingReqCount 条新申请' : '$_friendCount 位好友',
                    '/friends',
                  ),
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
      onTap: () async {
        await Navigator.of(context).pushNamed(route);
        if (mounted) _loadSummary();
      },
    );
  }

  Widget _profileCard(BuildContext context, MeUser? user) {
    final c = context.c;
    final profile = user?.profile;
    final displayName = user?.displayName ?? '未登录';
    final metaParts = <String>[];
    final g = genderLabel(profile?.gender);
    if (g.isNotEmpty) metaParts.add(g);
    final age = calcAgeFromBirthday(profile?.birthday);
    if (age != null) metaParts.add('$age');
    if (profile?.city != null && profile!.city!.trim().isNotEmpty) metaParts.add(profile.city!.trim());

    final schoolParts = <String>[];
    if (profile?.school != null && profile!.school!.trim().isNotEmpty) schoolParts.add(profile.school!.trim());
    if (profile?.majorOrJob != null && profile!.majorOrJob!.trim().isNotEmpty) schoolParts.add(profile.majorOrJob!.trim());

    final statusText = (profile?.currentStatus != null && profile!.currentStatus!.trim().isNotEmpty)
        ? '“${profile.currentStatus!.trim()}”'
        : '“点右上角铅笔，写一句此刻的状态吧。”';
    final tags = profile?.tags ?? const <TagModel>[];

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
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: user == null
                            ? null
                            : () async {
                                await Navigator.of(context).pushNamed(
                                  '/profile',
                                  arguments: ProfileArgs(user.id),
                                );
                                if (mounted) _loadSummary();
                              },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Avatar(
                              avatarInitial(displayName),
                              tone: user == null ? 'sun' : avatarToneForId(user.id),
                              size: 76,
                              imageUrl: profile?.avatarUrl,
                            ),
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
                                        displayName,
                                        style: uiSans(
                                          size: 24,
                                          weight: FontWeight.w700,
                                          color: c.ink,
                                          height: 1.3,
                                          letterSpacing: -0.48,
                                        ),
                                      ),
                                      if (tags.isNotEmpty) UniTag(tags.first.name, kind: UniTagKind.sun),
                                    ],
                                  ),
                                  if (metaParts.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(metaParts.join(' · '), style: uiSans(size: 13, color: c.muted, height: 1.55)),
                                  ],
                                  if (schoolParts.isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(schoolParts.join(' · '), style: uiSans(size: 13, color: c.muted, height: 1.55)),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconCircleButton(
                      'pencil-outline',
                      background: c.surface,
                      borderColor: Colors.transparent,
                      onTap: () async {
                        await Navigator.of(context).pushNamed('/edit-profile');
                        if (mounted) _loadSummary();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    statusText,
                    style: uiSans(size: 16, weight: FontWeight.w500, color: c.ink, height: 1.65),
                  ),
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < tags.length; i++)
                        UniTag(
                          '#${tags[i].name}',
                          kind: i == 0
                              ? UniTagKind.solidPrimary
                              : i == 2
                                  ? UniTagKind.sun
                                  : UniTagKind.neutral,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _stat(context, '$_friendCount', '好友'),
                        VerticalDivider(width: 1, thickness: 1, color: c.line),
                        _stat(context, '$_teamCount', '队伍'),
                        VerticalDivider(width: 1, thickness: 1, color: c.line),
                        _stat(context, '$_postCount', '动态'),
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
