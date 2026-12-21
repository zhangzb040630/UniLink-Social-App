import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _detail = TextEditingController();
  String? _reason;

  static const _options = ['广告或引流', '色情低俗', '人身攻击或骚扰', '诈骗或虚假信息', '其他让我不舒服的情况'];

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '举报', onBack: () => Navigator.of(context).pushReplacementNamed('/profile')),
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  const Avatar('野', tone: 'sun', size: 40),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('陈野', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                      const SizedBox(height: 1),
                      Text('举报对象：用户主页 · 提交后由平台核实', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ],
              ),
            ),
            Text('发生了什么？', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            for (var i = 0; i < _options.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _option(context, _options[i]),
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
                '提交举报',
                icon: 'flag-outline',
                block: true,
                onTap: () {
                  if (_reason == null) {
                    showUniToast(context, '请选择一项举报原因。');
                    return;
                  }
                  showUniToast(context, '举报已提交，平台会尽快核实。');
                  Navigator.of(context).maybePop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, String label) {
    final c = context.c;
    final selected = _reason == label;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _reason = label),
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
