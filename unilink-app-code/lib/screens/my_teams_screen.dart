import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/collection_widgets.dart';
import '../widgets/common.dart';

class MyTeamsScreen extends ConsumerStatefulWidget {
  const MyTeamsScreen({super.key});
  @override
  ConsumerState<MyTeamsScreen> createState() => _MyTeamsScreenState();
}

class _MyTeamsScreenState extends ConsumerState<MyTeamsScreen> {
  int _tab = 0;
  List<TeamCardModel> _created = const [];
  List<TeamCardModel> _joined = const [];
  int _createdTotal = 0;
  int _joinedTotal = 0;
  bool _loading = true;
  String? _error;
  bool _openingDetail = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = ref.read(teamRepositoryProvider);
    try {
      final createdFut = repo.listMyTeams(role: 'created', page: 1, pageSize: 50);
      final joinedFut = repo.listMyTeams(role: 'joined', page: 1, pageSize: 50);
      final createdPage = await createdFut;
      final joinedPage = await joinedFut;
      if (!mounted) return;
      setState(() {
        _created = createdPage.list;
        _createdTotal = createdPage.total;
        _joined = joinedPage.list;
        _joinedTotal = joinedPage.total;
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
        _error = '加载我的队伍失败，请重试。';
        _loading = false;
      });
    }
  }

  Future<void> _openEdit(TeamCardModel team) async {
    if (_openingDetail) return;
    _openingDetail = true;
    try {
      final detail = await ref.read(teamRepositoryProvider).getDetail(team.id);
      if (!mounted) return;
      final updated = await Navigator.of(context).pushNamed('/edit-team', arguments: EditTeamArgs(detail));
      if (updated == true && mounted) _load();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _openingDetail = false;
    }
  }

  Future<void> _openGroupChat(TeamCardModel team) async {
    if (_openingDetail) return;
    _openingDetail = true;
    try {
      final detail = await ref.read(teamRepositoryProvider).getDetail(team.id);
      if (!mounted) return;
      if (detail.conversationId != null) {
        await Navigator.of(context).pushNamed(
          '/group-chat',
          arguments: GroupChatArgs(
            conversationId: detail.conversationId!,
            teamId: detail.id,
            teamTitle: detail.title,
            teamDissolved: detail.dissolved,
          ),
        );
      } else {
        await Navigator.of(context).pushNamed('/team-detail', arguments: TeamDetailArgs(team.id));
      }
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } finally {
      _openingDetail = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopNav(title: '我的队伍', onBack: () => Navigator.of(context).maybePop()),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text('你发起和加入的小局，都在这里慢慢攒着。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
              ),
              SegmentedTabs(
                labels: const ['我创建的', '我加入的'],
                counts: [_createdTotal, _joinedTotal],
                selected: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Center(
                  child: Column(
                    children: [
                      Text(_error!, style: uiSans(size: 13, color: c.danger)),
                      const SizedBox(height: 10),
                      UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: _load),
                    ],
                  ),
                )
              else if (_tab == 0)
                _createdList(context)
              else
                _joinedList(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createdList(BuildContext context) {
    final c = context.c;
    if (_created.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.lineStrong),
        ),
        child: Column(
          children: [
            AppIcon('users-outline', size: 32, color: c.muted),
            const SizedBox(height: 8),
            Text('还没有发起过队伍', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 4),
            Text('约一件想做的事，同频的人会举手。', style: uiSans(size: 13, color: c.muted)),
            const SizedBox(height: 12),
            UniButton(
              '发起一个小局',
              kind: UniButtonKind.soft,
              small: true,
              onTap: () async {
                final created = await Navigator.of(context).pushNamed('/create-team');
                if (created == true && mounted) _load();
              },
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < _created.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _createdCard(context, _created[i]),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(
                child: Text('想发起新的小局？直接在这里创建。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  final created = await Navigator.of(context).pushNamed('/create-team');
                  if (created == true && mounted) _load();
                },
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      Text('去发起', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                      AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _createdCard(BuildContext context, TeamCardModel t) {
    final c = context.c;
    final thumb = t.title.trim().isNotEmpty ? t.title.trim().substring(0, 1) : '队';
    final countText = t.maxMembers != null ? '${t.memberCount} / ${t.maxMembers} 人' : '${t.memberCount} 人';
    return SavedTeamCard(
      thumb: thumb,
      kind: t.kindForThumb,
      title: t.title,
      meta: t.metaSummary,
      tags: [
        UniTag(t.ended ? '已结束' : (t.isFull ? '已满员' : '招募中'), kind: t.ended ? UniTagKind.neutral : UniTagKind.sun),
        UniTag(countText),
      ],
      onTap: () async {
        await Navigator.of(context).pushNamed('/team-detail', arguments: TeamDetailArgs(t.id));
        if (mounted) _load();
      },
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _openEdit(t),
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text('编辑', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
              ),
            ),
          ),
          if (t.joinType == 'APPROVAL')
            UniButton(
              '审批',
              small: true,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              onTap: () async {
                await Navigator.of(context).pushNamed(
                  '/team-approvals',
                  arguments: TeamApprovalsArgs(t.id, teamTitle: t.title),
                );
                if (mounted) _load();
              },
            ),
        ],
      ),
    );
  }

  Widget _joinedList(BuildContext context) {
    final c = context.c;
    if (_joined.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.lineStrong),
        ),
        child: Column(
          children: [
            AppIcon('users-outline', size: 32, color: c.muted),
            const SizedBox(height: 8),
            Text('还没有加入的队伍', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 4),
            Text('去队伍广场找一个合拍的小局吧。', style: uiSans(size: 13, color: c.muted)),
            const SizedBox(height: 12),
            UniButton(
              '去看看队伍',
              kind: UniButtonKind.soft,
              small: true,
              onTap: () => Navigator.of(context).pushReplacementNamed('/teams'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < _joined.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _joinedCard(context, _joined[i]),
        ],
        const SizedBox(height: 16),
        Center(child: Text('点击卡片可查看队伍详情。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
      ],
    );
  }

  Widget _joinedCard(BuildContext context, TeamCardModel t) {
    final c = context.c;
    final thumb = t.title.trim().isNotEmpty ? t.title.trim().substring(0, 1) : '队';
    final countText = t.maxMembers != null ? '${t.memberCount} / ${t.maxMembers} 人' : '${t.memberCount} 人';
    return SavedTeamCard(
      thumb: thumb,
      kind: t.kindForThumb,
      title: t.title,
      meta: t.metaSummary,
      tags: [
        UniTag(t.ended ? '已结束' : '已加入', kind: t.ended ? UniTagKind.neutral : UniTagKind.sage),
        UniTag(countText),
      ],
      onTap: () async {
        await Navigator.of(context).pushNamed('/team-detail', arguments: TeamDetailArgs(t.id));
        if (mounted) _load();
      },
      trailing: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openGroupChat(t),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('进群聊', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
                AppIcon('chevron-right-outline', size: 15, color: c.primarySoftInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
