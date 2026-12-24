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

class TeamsScreen extends ConsumerStatefulWidget {
  const TeamsScreen({super.key});
  @override
  ConsumerState<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends ConsumerState<TeamsScreen> {
  static const _pageSize = 20;

  List<TeamCardModel> _teams = const [];
  int _page = 1;
  int _total = 0;
  int _createdTotal = 0;
  int _joinedTotal = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      if (_loadingMore) return;
      setState(() => _loadingMore = true);
    }

    final targetPage = reset ? 1 : _page + 1;
    final repo = ref.read(teamRepositoryProvider);
    try {
      if (reset) {
        final teamsFut = repo.listTeams(page: targetPage, pageSize: _pageSize);
        final createdFut = repo.listMyTeams(role: 'created', page: 1, pageSize: 1);
        final joinedFut = repo.listMyTeams(role: 'joined', page: 1, pageSize: 1);
        final page = await teamsFut;
        var createdCount = _createdTotal;
        var joinedCount = _joinedTotal;
        try {
          final cPage = await createdFut;
          createdCount = cPage.total;
        } catch (_) {}
        try {
          final jPage = await joinedFut;
          joinedCount = jPage.total;
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _teams = page.list;
          _page = targetPage;
          _total = page.total;
          _createdTotal = createdCount;
          _joinedTotal = joinedCount;
          _loading = false;
          _loadingMore = false;
        });
      } else {
        final page = await repo.listTeams(page: targetPage, pageSize: _pageSize);
        if (!mounted) return;
        setState(() {
          _teams = [..._teams, ...page.list];
          _page = targetPage;
          _total = page.total;
          _loadingMore = false;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingMore = false;
        });
      } else {
        setState(() => _loadingMore = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _error = '加载队伍列表失败，请重试。';
          _loading = false;
          _loadingMore = false;
        });
      } else {
        setState(() => _loadingMore = false);
        showUniToast(context, '加载更多失败，请重试。');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'teams',
      child: RefreshIndicator(
        color: c.primary,
        backgroundColor: c.surface,
        onRefresh: () => _load(reset: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                kicker: '小一点的局 · 更容易开口',
                title: '找个局，一起呀。',
                trailing: IconCircleButton(
                  'plus-outline',
                  solid: true,
                  onTap: () async {
                    final created = await Navigator.of(context).pushNamed('/create-team');
                    if (created == true && mounted) _load(reset: true);
                  },
                ),
              ),
              _SearchRow(onTap: () => Navigator.of(context).pushNamed('/search')),
              const SizedBox(height: 12),
              _MyTeamsRow(
                createdCount: _createdTotal,
                joinedCount: _joinedTotal,
                onTap: () async {
                  await Navigator.of(context).pushNamed('/my-teams');
                  if (mounted) _load(reset: true);
                },
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Center(
                    child: Column(
                      children: [
                        Text(_error!, style: uiSans(size: 13, color: c.danger)),
                        const SizedBox(height: 10),
                        UniButton('重试', kind: UniButtonKind.secondary, small: true, onTap: () => _load(reset: true)),
                      ],
                    ),
                  ),
                )
              else if (_teams.isEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Column(
                    children: [
                      AppIcon('users-outline', size: 34, color: c.muted),
                      const SizedBox(height: 8),
                      Text('暂时还没有队伍', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink)),
                      const SizedBox(height: 4),
                      Text('点右上角「＋」发起第一个小局吧。', textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted)),
                      const SizedBox(height: 12),
                      UniButton(
                        '发起小局',
                        kind: UniButtonKind.soft,
                        small: true,
                        onTap: () async {
                          final created = await Navigator.of(context).pushNamed('/create-team');
                          if (created == true && mounted) _load(reset: true);
                        },
                      ),
                    ],
                  ),
                )
              else ...[
                for (var i = 0; i < _teams.length; i++) ...[
                  if (i > 0) const SizedBox(height: 22),
                  _TeamCard(
                    team: _teams[i],
                    onTap: () async {
                      await Navigator.of(context).pushNamed(
                        '/team-detail',
                        arguments: TeamDetailArgs(_teams[i].id),
                      );
                      if (mounted) _load(reset: true);
                    },
                  ),
                ],
                const SizedBox(height: 18),
                if (_teams.length < _total)
                  Center(
                    child: UniButton(
                      _loadingMore ? '加载中…' : '加载更多（${_teams.length} / $_total）',
                      kind: UniButtonKind.secondary,
                      small: true,
                      disabled: _loadingMore,
                      onTap: () => _load(reset: false),
                    ),
                  )
                else
                  Center(
                    child: Text(
                      '先到这里。没有合适的？点右上角「＋」，发起一个小局。',
                      textAlign: TextAlign.center,
                      style: uiSans(size: 12, color: c.muted, height: 1.6),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  final VoidCallback onTap;
  const _SearchRow({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.lineStrong),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              AppIcon('search-outline', size: 20, color: c.muted),
              const SizedBox(width: 8),
              Expanded(child: Text('搜队伍、活动或想做的事', style: uiSans(size: 14, color: c.muted, height: 1.4))),
              Text('搜索', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyTeamsRow extends StatelessWidget {
  final int createdCount;
  final int joinedCount;
  final VoidCallback onTap;
  const _MyTeamsRow({
    required this.createdCount,
    required this.joinedCount,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(20),
            boxShadow: c.shadowSm,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 51,
                height: 34,
                child: Stack(
                  children: [
                    _tinyTeam('市', c.coral, left: 0),
                    _tinyTeam('跑', const Color(0xFF2348D8), left: 17, outline: c.surface),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('我的队伍', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                    Text('$createdCount 个我创建的 · $joinedCount 个我加入的', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              AppIcon('chevron-right-outline', size: 20, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tinyTeam(String label, Color color, {required double left, Color? outline}) {
    return Positioned(
      left: left,
      top: 0,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: outline == null ? null : [BoxShadow(color: outline, spreadRadius: 2)],
        ),
        child: Text(label, style: uiSerif(size: 14, weight: FontWeight.w700, color: const Color(0xFFFFF9ED), height: 1)),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  final TeamCardModel team;
  final VoidCallback onTap;
  const _TeamCard({required this.team, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final stateLabel = team.ended ? '已结束' : (team.isFull ? '已满员' : '招募中');
    final stateColor = (team.ended || team.isFull) ? c.muted : c.sageInk;
    final roleLabel = switch (team.myRole) {
      'LEADER' => '我是队长',
      'MEMBER' => '已加入',
      'PENDING' => '审批中',
      _ => null,
    };
    final countText = team.maxMembers != null
        ? '${team.memberCount} / ${team.maxMembers} 人'
        : '${team.memberCount} 人已加入';

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.line),
            boxShadow: c.shadowSm,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TeamCover(team: team),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            team.title,
                            style: uiSerif(
                              size: 21,
                              weight: FontWeight.w800,
                              color: team.ended ? c.muted : c.ink,
                              height: 1.35,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          stateLabel,
                          style: uiSans(size: 12, weight: FontWeight.w600, color: stateColor, height: 1.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        if (team.eventTime != null)
                          _MetaItem(icon: 'calendar-outline', text: formatShortDateTime(team.eventTime)),
                        if (team.location?.trim().isNotEmpty == true)
                          _MetaItem(icon: 'map-pin-outline', text: team.location!.trim()),
                        _MetaItem(text: team.joinTypeLabel),
                        if (team.visibility == 'PRIVATE')
                          const _MetaItem(text: '私密'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                      child: Row(
                        children: [
                          Avatar(
                            avatarInitial(team.leader.nickname),
                            tone: avatarToneForId(team.leader.id),
                            size: 28,
                            imageUrl: team.leader.avatarUrl,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${team.leader.nickname}带队',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5),
                            ),
                          ),
                          if (roleLabel != null) ...[
                            UniTag(
                              roleLabel,
                              kind: team.myRole == 'PENDING' ? UniTagKind.sun : UniTagKind.sage,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(countText, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final String? icon;
  final String text;
  const _MetaItem({this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          AppIcon(icon!, size: 14, color: c.muted),
          const SizedBox(width: 4),
        ],
        Text(text, style: uiSans(size: 12, color: c.muted, height: 1.5)),
      ],
    );
  }
}

class _TeamCover extends StatelessWidget {
  final TeamCardModel team;
  const _TeamCover({required this.team});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final kind = team.kindForThumb;
    final resolved = AppConfig.resolveMediaUrl(team.coverUrl);

    LinearGradient grad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
      stops: [0, 0.54, 1],
    );
    if (kind == 'market') {
      grad = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2F5D50), Color(0xFF4B7E69), Color(0xFFE2AA51)],
        stops: [0, 0.55, 1],
      );
    } else if (kind == 'photo') {
      grad = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF273C68), Color(0xFF5C5D84), Color(0xFFC18E78)],
        stops: [0, 0.5, 1],
      );
    }

    final bigText = team.title.trim().length > 6 ? team.title.trim().substring(0, 6) : team.title.trim();

    final artFallback = Stack(
      children: [
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: grad))),
        Positioned(
          left: -20,
          bottom: -76,
          child: Transform.rotate(
            angle: -11 * math.pi / 180,
            child: Container(
              width: 322,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 20),
              ),
            ),
          ),
        ),
        Positioned(
          right: 26,
          top: 18,
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: c.sun.withValues(alpha: 0.88),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.16), spreadRadius: 12)],
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 14,
          right: 16,
          child: Text(
            bigText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: uiSerif(
              size: 26,
              weight: FontWeight.w800,
              color: const Color(0xFFFFF9ED),
              height: 1.12,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      height: 138,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
        child: resolved.isEmpty
            ? artFallback
            : Image.network(
                resolved,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 138,
                errorBuilder: (_, _, _) => artFallback,
              ),
      ),
    );
  }
}
