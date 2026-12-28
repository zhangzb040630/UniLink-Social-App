import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TeamDetailScreen extends ConsumerStatefulWidget {
  const TeamDetailScreen({super.key});
  @override
  ConsumerState<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends ConsumerState<TeamDetailScreen> {
  int? _teamId;
  bool _initialized = false;
  TeamDetailModel? _team;
  bool _loading = true;
  bool _likeBusy = false;
  bool _favBusy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is TeamDetailArgs) {
        _teamId = args.teamId;
      }
      _load();
    }
  }

  Future<void> _load() async {
    final teamId = _teamId;
    if (teamId == null) {
      setState(() {
        _error = '未指定要查看的队伍。';
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = _team == null;
      _error = null;
    });
    try {
      final detail = await ref.read(teamRepositoryProvider).getDetail(teamId);
      if (!mounted) return;
      setState(() {
        _team = detail;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '加载队伍详情失败，请重试。';
        _loading = false;
      });
    }
  }

  Future<void> _toggleLike() async {
    final team = _team;
    if (team == null || _likeBusy) return;
    _likeBusy = true;
    try {
      final repo = ref.read(teamRepositoryProvider);
      final res = team.liked ? await repo.unlikeTeam(team.id) : await repo.likeTeam(team.id);
      if (!mounted) return;
      setState(() {
        _team = _copyDetail(team, liked: res.liked, likeCount: res.likeCount);
      });
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _likeBusy = false;
    }
  }

  Future<void> _toggleFavorite() async {
    final team = _team;
    if (team == null || _favBusy) return;
    _favBusy = true;
    try {
      final repo = ref.read(teamRepositoryProvider);
      final res = team.favorited ? await repo.unfavoriteTeam(team.id) : await repo.favoriteTeam(team.id);
      if (!mounted) return;
      setState(() {
        _team = _copyDetail(team, favorited: res.favorited, favoriteCount: res.favoriteCount);
      });
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _favBusy = false;
    }
  }

  TeamDetailModel _copyDetail(
    TeamDetailModel t, {
    bool? liked,
    int? likeCount,
    bool? favorited,
    int? favoriteCount,
  }) {
    return TeamDetailModel(
      id: t.id,
      title: t.title,
      description: t.description,
      coverUrl: t.coverUrl,
      leader: t.leader,
      memberCount: t.memberCount,
      maxMembers: t.maxMembers,
      eventTime: t.eventTime,
      location: t.location,
      visibility: t.visibility,
      joinType: t.joinType,
      joinQuestion: t.joinQuestion,
      announcement: t.announcement,
      ended: t.ended,
      dissolved: t.dissolved,
      likeCount: likeCount ?? t.likeCount,
      favoriteCount: favoriteCount ?? t.favoriteCount,
      liked: liked ?? t.liked,
      favorited: favorited ?? t.favorited,
      myRole: t.myRole,
      myPendingRequestId: t.myPendingRequestId,
      pendingRequestCount: t.pendingRequestCount,
      conversationId: t.conversationId,
      members: t.members,
      createdAt: t.createdAt,
    );
  }

  void _openOpenJoin(TeamDetailModel team) {
    final c = context.c;
    final countDesc = team.maxMembers != null
        ? '已有 ${team.memberCount} 人加入，上限 ${team.maxMembers} 人'
        : '已有 ${team.memberCount} 人加入';
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '加入「${team.title}」？',
            subtitle: '加入后，你会出现在成员里，也能进入队伍群聊。',
            onClose: () => Navigator.of(context).pop(),
          ),
          _SummaryBox(children: [
            if (team.eventTime != null)
              _InfoLine(
                icon: 'calendar-outline',
                bg: c.primarySoft,
                fg: c.primarySoftInk,
                title: formatShortDateTime(team.eventTime),
              ),
            if (team.location?.trim().isNotEmpty == true)
              _InfoLine(
                icon: 'map-pin-outline',
                bg: c.sunSoft,
                fg: c.sunSoftInk,
                title: team.location!.trim(),
              ),
            _InfoLine(
              icon: 'users-outline',
              bg: c.sageSoft,
              fg: c.sageInk,
              title: countDesc,
            ),
          ]),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('确认加入', onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    final updated = await ref.read(teamRepositoryProvider).joinTeam(team.id);
                    if (!mounted) return;
                    setState(() => _team = updated);
                    showUniToast(context, '已加入「${team.title}」。');
                  } on ApiException catch (e) {
                    if (mounted) showUniToast(context, e.message);
                  } catch (_) {
                    if (mounted) showUniToast(context, '加入失败，请稍后重试。');
                  }
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmCancelRequest(TeamDetailModel team) {
    final reqId = team.myPendingRequestId;
    if (reqId == null) return;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '撤回入队申请？',
            subtitle: '撤回后需要重新答题提交申请。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('再等等', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认撤回',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(teamRepositoryProvider).cancelJoinRequest(team.id, reqId);
                      if (!mounted) return;
                      showUniToast(context, '已撤回入队申请。');
                      _load();
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openEditAnnouncement(TeamDetailModel team) {
    showUniSheet(
      context,
      _EditAnnouncementSheet(
        initialText: team.announcement ?? '',
        onSave: (text) async {
          final updated = await ref.read(teamRepositoryProvider).updateAnnouncement(team.id, text);
          if (mounted) {
            setState(() => _team = updated);
            showUniToast(context, '公告已更新。');
          }
        },
      ),
    );
  }

  void _confirmRemoveMember(TeamDetailModel team, TeamMemberModel member) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '移出 ${member.user.nickname}？',
            subtitle: '移出后 TA 将退出本队伍与队伍群聊。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认移出',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(teamRepositoryProvider).removeMember(team.id, member.user.id);
                      if (!mounted) return;
                      showUniToast(context, '已移出 ${member.user.nickname}。');
                      _load();
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmLeaveTeam(TeamDetailModel team) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '退出「${team.title}」？',
            subtitle: '退出后你将不再接收该队伍群聊消息。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认退出',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(teamRepositoryProvider).leaveTeam(team.id);
                      if (!mounted) return;
                      showUniToast(context, '已退出队伍。');
                      _load();
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDissolveTeam(TeamDetailModel team) {
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '解散「${team.title}」？',
            subtitle: '解散后成员无法再加入，群聊将转为只读历史。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('取消', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '确认解散',
                  kind: UniButtonKind.danger,
                  onTap: () async {
                    Navigator.of(context).pop();
                    try {
                      await ref.read(teamRepositoryProvider).dissolveTeam(team.id);
                      if (!mounted) return;
                      showUniToast(context, '队伍已解散。');
                      _load();
                    } on ApiException catch (e) {
                      if (mounted) showUniToast(context, e.message);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openMore(TeamDetailModel team) {
    final c = context.c;
    final rows = <Widget>[];

    if (team.isLeader && !team.dissolved) {
      rows.add(
        UniListRow(
          leading: SizedBox(width: 24, height: 28, child: AppIcon('pencil-outline', size: 20, color: c.ink2)),
          title: '编辑队伍',
          subtitle: '修改名称、时间、地点或加入方式',
          onTap: () async {
            Navigator.of(context).pop();
            final updated = await Navigator.of(context).pushNamed('/edit-team', arguments: EditTeamArgs(team));
            if (updated == true && mounted) _load();
          },
        ),
      );
      rows.add(
        UniListRow(
          leading: SizedBox(width: 24, height: 28, child: AppIcon('bell-outline', size: 20, color: c.ink2)),
          title: '编辑公告',
          subtitle: '给队里的大家发一句提醒',
          onTap: () {
            Navigator.of(context).pop();
            _openEditAnnouncement(team);
          },
        ),
      );
      if (team.joinType == 'APPROVAL' || (team.pendingRequestCount ?? 0) > 0) {
        rows.add(
          UniListRow(
            leading: SizedBox(width: 24, height: 28, child: AppIcon('user-check-outline', size: 20, color: c.primarySoftInk)),
            title: '审批申请',
            subtitle: (team.pendingRequestCount ?? 0) > 0 ? '${team.pendingRequestCount} 份待处理' : '查看入队申请',
            onTap: () async {
              Navigator.of(context).pop();
              await Navigator.of(context).pushNamed(
                '/team-approvals',
                arguments: TeamApprovalsArgs(team.id, teamTitle: team.title),
              );
              if (mounted) _load();
            },
          ),
        );
      }
      rows.add(
        UniListRow(
          leading: SizedBox(width: 24, height: 28, child: AppIcon('trash-outline', size: 20, color: c.coralInk)),
          title: '解散队伍',
          titleColor: c.coralInk,
          subtitle: '解散后不可恢复，群聊变为只读',
          onTap: () {
            Navigator.of(context).pop();
            _confirmDissolveTeam(team);
          },
        ),
      );
    } else {
      if (team.isMember && !team.dissolved) {
        rows.add(
          UniListRow(
            leading: SizedBox(width: 24, height: 28, child: AppIcon('logout-outline', size: 20, color: c.coralInk)),
            title: '退出队伍',
            titleColor: c.coralInk,
            subtitle: '退出后将不再留在成员列表与群聊中',
            onTap: () {
              Navigator.of(context).pop();
              _confirmLeaveTeam(team);
            },
          ),
        );
      }
      rows.add(
        UniListRow(
          leading: SizedBox(width: 24, height: 28, child: AppIcon('flag-outline', size: 20, color: c.muted)),
          title: '举报队伍',
          subtitle: '广告、虚假活动或其他不合适的内容',
          onTap: () {
            Navigator.of(context).pop();
            Navigator.of(context).pushNamed(
              '/report',
              arguments: ReportArgs(
                targetType: 'TEAM',
                targetId: team.id,
                targetName: team.title,
                targetSub: '${team.leader.nickname}带队',
              ),
            );
          },
        ),
      );
    }

    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(title: '更多操作', onClose: () => Navigator.of(context).pop()),
          UniListCard(children: rows),
          const SizedBox(height: 16),
          UniButton('取消', kind: UniButtonKind.secondary, block: true, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  void _openGroupChat(TeamDetailModel team) {
    final convId = team.conversationId;
    if (convId == null) {
      showUniToast(context, '群聊暂未就绪，请稍后再试。');
      return;
    }
    Navigator.of(context).pushNamed(
      '/group-chat',
      arguments: GroupChatArgs(
        conversationId: convId,
        teamId: team.id,
        teamTitle: team.title,
        teamDissolved: team.dissolved,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final team = _team;
    final statusTag = team == null
        ? null
        : team.dissolved
            ? const UniTag('已解散', kind: UniTagKind.coral)
            : team.ended
                ? const UniTag('已结束')
                : team.isFull
                    ? const UniTag('已满员', kind: UniTagKind.sun)
                    : const UniTag('招募中', kind: UniTagKind.sage);

    return UniScaffold(
      homeBar: false,
      bottom: team == null ? null : _dock(context, team),
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(
                title: '队伍详情',
                onBack: () => Navigator.of(context).maybePop(),
                trailing: team == null
                    ? const SizedBox(width: 44, height: 44)
                    : IconCircleButton('dots-outline', onTap: () => _openMore(team)),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null || team == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error ?? '队伍不存在或已不可见。', style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 12),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: _load),
                      ],
                    ),
                  ),
                )
              else ...[
                if (team.isLeader && !team.dissolved && (team.pendingRequestCount ?? 0) > 0) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await Navigator.of(context).pushNamed(
                        '/team-approvals',
                        arguments: TeamApprovalsArgs(team.id, teamTitle: team.title),
                      );
                      if (mounted) _load();
                    },
                    child: NoticeBox(
                      icon: 'user-check-outline',
                      kind: UniTagKind.sun,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '有 ${team.pendingRequestCount} 份入队申请等待你审批。',
                              style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink),
                            ),
                          ),
                          Text('去审批', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk)),
                          AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: c.line),
                    boxShadow: c.shadowMd,
                  ),
                  child: Column(
                    children: [
                      _cover(context, team),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        team.title,
                                        style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.35, letterSpacing: -0.55),
                                      ),
                                      if (statusTag != null) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            statusTag,
                                            if (team.visibility == 'PRIVATE')
                                              const UniTag('私密队伍'),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconAction(
                                  team.liked ? 'heart-filled' : 'heart-outline',
                                  '${team.likeCount}',
                                  active: team.liked,
                                  activeColor: c.coral,
                                  onTap: _toggleLike,
                                ),
                                IconAction(
                                  team.favorited ? 'bookmark-filled' : 'bookmark-outline',
                                  '${team.favoriteCount}',
                                  active: team.favorited,
                                  activeColor: c.primarySoftInk,
                                  onTap: _toggleFavorite,
                                ),
                              ],
                            ),
                            if (team.description?.trim().isNotEmpty == true) ...[
                              const SizedBox(height: 10),
                              Text(team.description!.trim(), style: uiSans(size: 15, color: c.ink2, height: 1.72)),
                            ],
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.only(top: 14),
                              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                              child: Row(
                                children: [
                                  Avatar(
                                    avatarInitial(team.leader.nickname),
                                    tone: avatarToneForId(team.leader.id),
                                    size: 34,
                                    imageUrl: team.leader.avatarUrl,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                team.leader.nickname,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const UniTag('队长', kind: UniTagKind.sun),
                                          ],
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          team.createdAt != null ? '发起于 ${formatRelativeTime(team.createdAt)}' : '队伍发起人',
                                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(team.leader.id)),
                                    child: SizedBox(
                                      height: 44,
                                      child: Row(
                                        children: [
                                          Text('看看队长', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                                          AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SummaryBox(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  children: [
                    _InfoLine(
                      icon: 'calendar-outline',
                      bg: c.primarySoft,
                      fg: c.primarySoftInk,
                      title: team.eventTime != null ? formatShortDateTime(team.eventTime) : '时间待定',
                      sub: team.ended ? '活动已结束' : '活动截止时间',
                    ),
                    _InfoLine(
                      icon: 'map-pin-outline',
                      bg: c.sunSoft,
                      fg: c.sunSoftInk,
                      title: team.location?.trim().isNotEmpty == true ? team.location!.trim() : '地点待定',
                      sub: '集合地点',
                    ),
                    _InfoLine(
                      icon: 'users-outline',
                      bg: c.sageSoft,
                      fg: c.sageInk,
                      title: '${team.maxMembers != null ? '${team.memberCount} / ${team.maxMembers} 人' : '${team.memberCount} 人'} · ${team.joinTypeLabel}',
                      sub: team.visibility == 'PRIVATE' ? '私密队伍 · 不出现在公开列表' : '公开队伍',
                    ),
                  ],
                ),
                if (team.announcement?.trim().isNotEmpty == true || (team.isLeader && !team.dissolved)) ...[
                  const SizedBox(height: 18),
                  Transform.rotate(
                    angle: -0.6 * math.pi / 180,
                    child: PaperCard(
                      tape: true,
                      padding: const EdgeInsets.fromLTRB(16, 19, 16, 14),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('队长的小公告', style: uiSans(size: 12, weight: FontWeight.w700, color: c.coralInk, height: 1.5, letterSpacing: 0.72)),
                                const Spacer(),
                                if (team.isLeader && !team.dissolved)
                                  InkWell(
                                    onTap: () => _openEditAnnouncement(team),
                                    child: Text('编辑公告', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              team.announcement?.trim().isNotEmpty == true
                                  ? team.announcement!.trim()
                                  : '还没有公告，点击右上角给队员们留一句话吧。',
                              style: uiSans(
                                size: 14,
                                weight: FontWeight.w500,
                                color: team.announcement?.trim().isNotEmpty == true ? c.ink : c.muted,
                                height: 1.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: SectionTitle('已经在一起的人', padding: EdgeInsets.only(top: 12, bottom: 10))),
                    Text(
                      team.maxMembers != null ? '${team.memberCount} / ${team.maxMembers} 人' : '${team.memberCount} 人',
                      style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in team.members)
                      _MemberPill(
                        member: m,
                        canRemove: team.isLeader && !team.dissolved && m.role != 'LEADER',
                        onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(m.user.id)),
                        onRemove: () => _confirmRemoveMember(team, m),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _cover(BuildContext context, TeamDetailModel team) {
    final c = context.c;
    final resolved = AppConfig.resolveMediaUrl(team.coverUrl);
    final fallback = Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
                stops: [0, 0.54, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: -20,
          bottom: -82,
          child: Transform.rotate(
            angle: -11 * math.pi / 180,
            child: Container(
              width: 340,
              height: 205,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.23), width: 22),
              ),
            ),
          ),
        ),
        Positioned(
          top: 20,
          right: 28,
          child: Container(
            width: 94,
            height: 94,
            decoration: BoxDecoration(
              color: c.sun,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.17), spreadRadius: 15)],
            ),
          ),
        ),
      ],
    );
    return SizedBox(
      height: 170,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        child: resolved.isEmpty
            ? fallback
            : Image.network(
                resolved,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 170,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }

  Widget _dock(BuildContext context, TeamDetailModel team) {
    final c = context.c;
    Widget button;
    String hint;

    if (team.dissolved) {
      if (team.isMember && team.conversationId != null) {
        button = UniButton(
          '查看历史群聊',
          icon: 'message-outline',
          kind: UniButtonKind.secondary,
          block: true,
          onTap: () => _openGroupChat(team),
        );
        hint = '队伍已解散 · 历史群聊仅支持查看';
      } else {
        button = const UniButton('队伍已解散', kind: UniButtonKind.secondary, block: true, disabled: true);
        hint = '该队伍已解散，无法再加入';
      }
    } else if (team.isMember) {
      button = UniButton(
        '进入群聊',
        icon: 'message-outline',
        block: true,
        onTap: () => _openGroupChat(team),
      );
      hint = team.isLeader ? '你是队长 · 可在右上角编辑队伍或管理成员' : '已加入队伍 · 进入群聊和大家打招呼';
    } else if (team.isPending) {
      button = UniButton(
        '撤回入队申请',
        kind: UniButtonKind.danger,
        block: true,
        onTap: () => _confirmCancelRequest(team),
      );
      hint = '申请审核中，等队长回应';
    } else if (team.ended) {
      button = const UniButton('活动已结束', kind: UniButtonKind.secondary, block: true, disabled: true);
      hint = '去看看其他正在招募的小局吧';
    } else if (team.isFull) {
      button = const UniButton('队伍人数已满', kind: UniButtonKind.secondary, block: true, disabled: true);
      hint = '人数已满，可以先收藏或点赞';
    } else if (team.joinType == 'APPROVAL') {
      button = UniButton(
        '答题申请入队',
        block: true,
        trailingIcon: 'arrow-right-outline',
        onTap: () async {
          final submitted = await Navigator.of(context).pushNamed(
            '/join-answer',
            arguments: JoinAnswerArgs(
              teamId: team.id,
              teamTitle: team.title,
              joinQuestion: team.joinQuestion,
            ),
          );
          if (submitted == true && mounted) _load();
        },
      );
      hint = '需要回答队长的小问题并等待审核';
    } else if (team.joinType == 'PASSWORD') {
      button = UniButton(
        '输入密码入队',
        block: true,
        icon: 'lock-outline',
        onTap: () async {
          final joined = await Navigator.of(context).pushNamed(
            '/join-password',
            arguments: JoinPasswordArgs(teamId: team.id, teamTitle: team.title),
          );
          if (joined == true && mounted) _load();
        },
      );
      hint = '向队长获取 6–20 位队伍密码即可加入';
    } else {
      button = UniButton(
        '加入队伍',
        block: true,
        trailingIcon: 'arrow-right-outline',
        onTap: () => _openOpenJoin(team),
      );
      hint = '自由加入 · 加入后可以直接进群聊';
    }

    return Container(
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      padding: const EdgeInsets.only(top: 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: button),
          const SizedBox(height: 5),
          Text(hint, textAlign: TextAlign.center, style: uiSans(size: 12, color: c.muted, height: 1.45)),
          const UniBottomSafeGap(),
        ],
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  const _SummaryBox({required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6)});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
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

class _InfoLine extends StatelessWidget {
  final String icon, title;
  final String? sub;
  final Color bg, fg;
  const _InfoLine({required this.icon, required this.bg, required this.fg, required this.title, this.sub});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: AppIcon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: uiSans(size: 14, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                if (sub != null) ...[
                  const SizedBox(height: 1),
                  Text(sub!, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberPill extends StatelessWidget {
  final TeamMemberModel member;
  final bool canRemove;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  const _MemberPill({
    required this.member,
    required this.canRemove,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final isLeader = member.role == 'LEADER';
    return GestureDetector(
      onTap: onTap,
      onLongPress: canRemove ? onRemove : null,
      child: Container(
        padding: EdgeInsets.fromLTRB(5, 5, canRemove ? 6 : 11, 5),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Avatar(
              avatarInitial(member.user.nickname),
              tone: avatarToneForId(member.user.id),
              size: 30,
              imageUrl: member.user.avatarUrl,
            ),
            const SizedBox(width: 7),
            Text(member.user.nickname, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.4)),
            if (isLeader) ...[
              const SizedBox(width: 5),
              Text('队长', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
            ],
            if (canRemove) ...[
              const SizedBox(width: 4),
              InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: AppIcon('x-outline', size: 14, color: c.muted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditAnnouncementSheet extends StatefulWidget {
  final String initialText;
  final Future<void> Function(String text) onSave;
  const _EditAnnouncementSheet({required this.initialText, required this.onSave});

  @override
  State<_EditAnnouncementSheet> createState() => _EditAnnouncementSheetState();
}

class _EditAnnouncementSheetState extends State<_EditAnnouncementSheet> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.onSave(_ctrl.text);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, '保存失败，请重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        UniSheetHeader(
          title: '编辑队伍公告',
          subtitle: '集合变动或行前提醒都可以写在这里（最多 500 字）。',
          onClose: () => Navigator.of(context).pop(),
        ),
        UniTextField(
          controller: _ctrl,
          hint: '例如：今晚 19:00 断桥见，记得穿亮一点。',
          maxLines: 5,
          maxLength: 500,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: UniButton(
                '取消',
                kind: UniButtonKind.secondary,
                disabled: _saving,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniButton(
                _saving ? '保存中…' : '保存公告',
                disabled: _saving,
                onTap: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
