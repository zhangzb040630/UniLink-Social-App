import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TeamApprovalsScreen extends ConsumerStatefulWidget {
  const TeamApprovalsScreen({super.key});
  @override
  ConsumerState<TeamApprovalsScreen> createState() => _TeamApprovalsScreenState();
}

class _TeamApprovalsScreenState extends ConsumerState<TeamApprovalsScreen> {
  TeamApprovalsArgs? _args;
  bool _initialized = false;
  TeamDetailModel? _team;
  List<TeamJoinRequestModel> _requests = const [];
  final Set<int> _busyIds = {};
  bool _loading = true;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is TeamApprovalsArgs) {
        _args = args;
        _load();
      } else {
        _loading = false;
        _error = '未指定要审批的队伍。';
      }
    }
  }

  Future<void> _load() async {
    final args = _args;
    if (args == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = ref.read(teamRepositoryProvider);
    try {
      final detailFut = repo.getDetail(args.teamId);
      final reqFut = repo.listJoinRequests(args.teamId, status: 'PENDING', page: 1, pageSize: 50);
      final detail = await detailFut;
      final page = await reqFut;
      if (!mounted) return;
      setState(() {
        _team = detail;
        _requests = page.list;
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
        _error = '加载入队申请失败，请重试。';
        _loading = false;
      });
    }
  }

  Future<void> _handleRequest(TeamJoinRequestModel req, {required bool approve}) async {
    final args = _args;
    if (args == null || _busyIds.contains(req.id)) return;
    setState(() => _busyIds.add(req.id));
    final repo = ref.read(teamRepositoryProvider);
    try {
      if (approve) {
        await repo.approveJoinRequest(args.teamId, req.id);
      } else {
        await repo.rejectJoinRequest(args.teamId, req.id);
      }
      if (!mounted) return;
      setState(() {
        _requests = _requests.where((e) => e.id != req.id).toList();
        _busyIds.remove(req.id);
      });
      showUniToast(context, approve ? '已同意 ${req.applicant.nickname} 入队。' : '已婉拒 ${req.applicant.nickname} 的申请。');
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busyIds.remove(req.id));
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyIds.remove(req.id));
      showUniToast(context, '操作失败，请稍后重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final title = _team?.title ?? _args?.teamTitle ?? '队伍审批';
    final thumb = title.trim().isNotEmpty ? title.trim().substring(0, 1) : '队';
    final memberText = _team == null
        ? ''
        : (_team!.maxMembers != null ? '${_team!.memberCount} / ${_team!.maxMembers} 人' : '${_team!.memberCount} 人');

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
              TopNav(title: '审批申请', onBack: () => Navigator.of(context).maybePop()),
              Container(
                margin: const EdgeInsets.only(bottom: 13),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF3E7F70), Color(0xFFB7C6A0)],
                        ),
                      ),
                      child: Text(thumb, style: uiSerif(size: 20, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                          const SizedBox(height: 2),
                          Text(
                            '${memberText.isNotEmpty ? '$memberText · ' : ''}${_requests.length} 份待处理',
                            style: uiSans(size: 12, color: c.muted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('看看答案，再决定要不要一起。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
              ),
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
              else if (_requests.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: c.lineStrong)),
                  child: Column(
                    children: [
                      AppIcon('user-check-outline', size: 36, color: c.sage),
                      const SizedBox(height: 6),
                      Text('暂无待处理的入队申请', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.7)),
                      const SizedBox(height: 2),
                      Text('新的申请会出现在这里，有空再来看看。', textAlign: TextAlign.center, style: uiSans(size: 14, color: c.muted, height: 1.7)),
                      const SizedBox(height: 10),
                      UniButton('返回', kind: UniButtonKind.secondary, small: true, onTap: () => Navigator.of(context).maybePop()),
                    ],
                  ),
                )
              else ...[
                for (var i = 0; i < _requests.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _requestCard(context, _requests[i]),
                ],
                const SizedBox(height: 14),
                Center(child: Text('同意后，对方会收到通知并出现在成员里。', style: uiSans(size: 12, color: c.muted, height: 1.65))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _requestCard(BuildContext context, TeamJoinRequestModel req) {
    final c = context.c;
    final busy = _busyIds.contains(req.id);
    final question = _team?.joinQuestion?.trim();
    final facts = [req.applicant.metaSummary, req.applicant.roleSummary].where((e) => e.isNotEmpty).join(' · ');

    return UniCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pushNamed('/profile', arguments: ProfileArgs(req.applicant.id)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Avatar(
                  avatarInitial(req.applicant.nickname),
                  tone: avatarToneForId(req.applicant.id),
                  size: 44,
                  imageUrl: req.applicant.avatarUrl,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(req.applicant.nickname, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(facts, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ],
                  ),
                ),
                Text(formatRelativeTime(req.createdAt), style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon('message-outline', size: 15, color: c.ink2),
                    const SizedBox(width: 5),
                    Text('TA 的回答', style: uiSans(size: 12, weight: FontWeight.w700, color: c.ink2, height: 1.5)),
                  ],
                ),
                if (question != null && question.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('“$question”', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.6)),
                ],
                const SizedBox(height: 6),
                Text(
                  req.answer?.trim().isNotEmpty == true ? req.answer!.trim() : '未填写回答。',
                  style: uiSans(size: 14, color: c.ink, height: 1.72),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: UniButton(
                  busy ? '处理中…' : '婉拒',
                  kind: UniButtonKind.secondary,
                  small: true,
                  disabled: busy,
                  onTap: () => _handleRequest(req, approve: false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: UniButton(
                  busy ? '处理中…' : '同意入队',
                  small: true,
                  disabled: busy,
                  onTap: () => _handleRequest(req, approve: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
