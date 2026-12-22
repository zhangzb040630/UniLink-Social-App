import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/friend/providers/friend_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});
  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _detail = TextEditingController();
  String? _reasonCode;
  bool _submitting = false;

  static const _options = [
    ('SPAM', '广告或引流'),
    ('ADULT', '色情低俗'),
    ('ABUSE', '人身攻击或骚扰'),
    ('FRAUD', '诈骗或虚假信息'),
    ('OTHER', '其他让我不舒服的情况'),
  ];

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  String _targetTypeLabel(String type) => switch (type) {
        'USER' => '用户主页',
        'POST' => '动态',
        'COMMENT' => '评论',
        'TEAM' => '队伍',
        _ => '内容',
      };

  Future<void> _submit(ReportArgs args) async {
    if (_submitting) return;
    if (_reasonCode == null) {
      showUniToast(context, '请选择一项举报原因。');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(friendRepositoryProvider).submitReport(
            targetType: args.targetType,
            targetId: args.targetId,
            reason: _reasonCode!,
            description: _detail.text,
          );
      if (!mounted) return;
      showUniToast(context, '举报已提交，平台会尽快核实。');
      Navigator.of(context).maybePop();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '提交失败，请重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final args = rawArgs is ReportArgs ? rawArgs : null;

    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '举报', onBack: () => Navigator.of(context).maybePop()),
            if (args == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text('缺少举报对象信息，请返回重试。', style: uiSans(size: 14, color: c.muted)),
                ),
              )
            else ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Avatar(avatarInitial(args.targetName), tone: avatarToneForId(args.targetId), size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(args.targetName, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                          const SizedBox(height: 1),
                          Text(
                            args.targetSub.isNotEmpty
                                ? args.targetSub
                                : '举报对象：${_targetTypeLabel(args.targetType)} · 提交后由平台核实',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uiSans(size: 12, color: c.muted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text('发生了什么？', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
              const SizedBox(height: 8),
              for (var i = 0; i < _options.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _option(context, _options[i].$1, _options[i].$2),
              ],
              const SizedBox(height: 15),
              const FieldLabel('补充说明', hint: '· 选填，最多 300 字'),
              const SizedBox(height: 7),
              UniTextField(controller: _detail, hint: '可以写清楚发生了什么、在哪个页面看到的。', maxLines: 4, maxLength: 300),
              const SizedBox(height: 7),
              Text('你的补充会帮助平台更快判断。举报内容只有处理人员能看到。', style: uiSans(size: 12, color: c.muted, height: 1.65)),
              const SizedBox(height: 15),
              SizedBox(
                height: 50,
                child: UniButton(
                  _submitting ? '正在提交…' : '提交举报',
                  icon: _submitting ? null : 'flag-outline',
                  block: true,
                  disabled: _submitting,
                  onTap: () => _submit(args),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, String code, String label) {
    final c = context.c;
    final selected = _reasonCode == code;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _reasonCode = code),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? c.primarySoft : c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? c.primary : c.line),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? c.primary : c.lineStrong, width: 1.5),
              ),
              child: selected
                  ? Container(width: 8.4, height: 8.4, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle))
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: uiSans(
                  size: 14,
                  weight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? c.primarySoftInk : c.ink,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
