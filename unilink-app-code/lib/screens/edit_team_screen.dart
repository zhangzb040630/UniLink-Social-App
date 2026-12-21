import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class EditTeamScreen extends StatefulWidget {
  const EditTeamScreen({super.key});
  @override
  State<EditTeamScreen> createState() => _EditTeamScreenState();
}

class _EditTeamScreenState extends State<EditTeamScreen> {
  final _title = TextEditingController(text: '周末拍花小队');
  final _desc = TextEditingController(text: '周日上午去太子湾公园拍郁金香，边走边拍，零基础也欢迎。');
  final _date = TextEditingController(text: '2026-12-20');
  final _time = TextEditingController(text: '09:30');
  final _place = TextEditingController(text: '太子湾公园 北门');
  final _limit = TextEditingController(text: '6');
  int _visibility = 0;
  int _join = 1;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _date.dispose();
    _time.dispose();
    _place.dispose();
    _limit.dispose();
    super.dispose();
  }

  void _submit() {
    if (_title.text.trim().isEmpty) {
      showUniToast(context, '队伍名称不能为空。');
      return;
    }
    final n = int.tryParse(_limit.text.trim());
    if (n == null || n < 4 || n > 500) {
      showUniToast(context, '目前已有 4 位成员，上限需要在 4–500 之间。');
      return;
    }
    showUniToast(context, '队伍修改已保存。');
    Navigator.of(context).pushReplacementNamed('/my-teams');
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
            TopNav(title: '编辑队伍', onBack: () => Navigator.of(context).pushReplacementNamed('/my-teams')),
            Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Text('把变化说清楚，已加入的成员会收到更新提醒。', style: uiSans(size: 14, color: c.ink2, height: 1.7)),
            ),
            _cover(context),
            const SizedBox(height: 15),
            _field(context, '队伍名称', UniTextField(controller: _title, hint: '周末拍花小队', maxLength: 30)),
            const SizedBox(height: 14),
            _field(
              context,
              '一句描述',
              SizedBox(
                height: 104,
                child: UniTextField(controller: _desc, hint: '说清楚想做什么、适合什么样的人。', expands: true, maxLength: 500),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _field(context, '活动日期', UniTextField(controller: _date, hint: '2026-12-20'))),
                const SizedBox(width: 10),
                Expanded(child: _field(context, '时间', UniTextField(controller: _time, hint: '09:30'))),
              ],
            ),
            const SizedBox(height: 14),
            _field(context, '在哪里集合', UniTextField(controller: _place, hint: '太子湾公园 北门')),
            const SizedBox(height: 14),
            Text('谁可以看见', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterPill('公开', active: _visibility == 0, onTap: () => setState(() => _visibility = 0)),
                FilterPill('私密', active: _visibility == 1, onTap: () => setState(() => _visibility = 1)),
              ],
            ),
            const SizedBox(height: 14),
            Text('怎么加入', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill('自由加入', active: _join == 0, onTap: () => setState(() => _join = 0)),
                FilterPill('答题审核', active: _join == 1, onTap: () => setState(() => _join = 1)),
                FilterPill('密码加入', active: _join == 2, onTap: () => setState(() => _join = 2)),
              ],
            ),
            const SizedBox(height: 8),
            Text('当前用一道小问题审核入队申请，新申请会在「审批 1」里等你。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
            const SizedBox(height: 14),
            SizedBox(
              width: 142,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _field(
                    context,
                    '人数上限',
                    UniTextField(controller: _limit, hint: '6', keyboardType: TextInputType.number, maxLength: 3),
                  ),
                  const SizedBox(height: 7),
                  Text('目前已有 4 位成员，上限不能低于 4 人。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                ],
              ),
            ),
            // .edit-team-actions 的 gap 14 + margin-top 4 + padding-top 3
            const SizedBox(height: 21),
            Row(
              children: [
                Expanded(
                  flex: 80,
                  child: SizedBox(
                    height: 50,
                    child: UniButton('取消', kind: UniButtonKind.secondary, block: true, onTap: () => Navigator.of(context).pushReplacementNamed('/my-teams')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 120,
                  child: SizedBox(
                    height: 50,
                    child: UniButton('保存修改', block: true, trailingIcon: 'check-outline', onTap: _submit),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String label, Widget field, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, hint: hint),
        const SizedBox(height: 7),
        field,
      ],
    );
  }

  Widget _cover(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 132,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3D6B5E), Color(0xFF789782), Color(0xFFE0BB80)],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -40,
              right: -24,
              child: Container(
                width: 142,
                height: 142,
                decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.88), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: -38,
              bottom: -92,
              child: Transform.rotate(
                angle: -8 * math.pi / 180,
                child: Container(
                  width: 280,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.17), width: 20),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 15,
              left: 16,
              child: Text('SUNDAY · FLOWER WALK', style: uiSans(size: 12, weight: FontWeight.w700, color: const Color(0xFFFFF9ED), height: 1.5, letterSpacing: 1.2)),
            ),
            Positioned(
              left: 16,
              bottom: 14,
              child: Text('去拍\n郁金香？', style: uiSerif(size: 28, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1.15, letterSpacing: -0.56)),
            ),
            Positioned(
              top: 9,
              right: 9,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => showUniToast(context, '自定义封面上传会在完整版本里展开。'),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0x4D17223B),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon('camera-outline', size: 17, color: Color(0xFFFFF9ED)),
                      const SizedBox(width: 5),
                      Text('换一张', style: uiSans(size: 12, weight: FontWeight.w600, color: const Color(0xFFFFF9ED), height: 1.4)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
