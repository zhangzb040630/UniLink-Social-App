import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final Set<String> _selected = {'夜跑', '摄影', '零基础友好'};
  final _status = TextEditingController(text: '今晚想沿西湖跑 5 公里，有人一起吗？');

  static const _groups = [
    ('兴趣', '你愿意花时间的事', ['夜跑', '摄影', '羽毛球', '逛早市', '手机摄影', '桌游', 'Citywalk', '太极入门']),
    ('身份', '现在的你', ['学生', '上班族', '自由职业', '退休', '新杭州人']),
    ('此刻想要', '想遇见怎样的搭子', ['找搭子', '零基础友好', '周末有空', '想认识邻居']),
  ];

  @override
  void dispose() {
    _status.dispose();
    super.dispose();
  }

  void _toggle(String tag) {
    setState(() {
      if (_selected.contains(tag)) {
        _selected.remove(tag);
      } else {
        if (_selected.length >= 5) {
          showUniToast(context, '最多先选 5 个标签，留点空间慢慢认识。');
          return;
        }
        _selected.add(tag);
      }
    });
  }

  void _next() {
    if (_selected.length < 3) {
      showUniToast(context, '先选 3 个标签，之后随时可以改。');
      return;
    }
    if (_status.text.trim().isEmpty) {
      showUniToast(context, '写一句此刻的状态，更容易被同频的人看见。');
      return;
    }
    Navigator.of(context).pushReplacementNamed('/plaza');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // .pagebar padding-top:4px
            const SizedBox(height: 4),
            const Kicker('STEP 01 / 02 · 先认识一下'),
            Text(
              '先让大家认识你，\n一点点就好。',
              style: uiSerif(
                size: 28,
                weight: FontWeight.w800,
                color: c.ink,
                height: 1.22,
                letterSpacing: -0.84,
              ),
            ),
            // pagebar padding-bottom:14 + margin-bottom:4 + progress-row margin-top:4
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _bar(c.primary)),
                      const SizedBox(width: 5),
                      Expanded(child: _bar(c.lineStrong)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '01 / 02',
                  style: uiSans(
                    size: 12,
                    weight: FontWeight.w700,
                    color: c.muted,
                    height: 1.4,
                    letterSpacing: 0.72,
                  ),
                ),
              ],
            ),
            // progress-row margin-bottom:18
            const SizedBox(height: 18),
            Text(
              '先选 3–5 个标签，再写一句此刻的状态。不用完整，真实就好。',
              style: uiSans(size: 13, color: c.ink2, height: 1.7),
            ),
            // 与设计稿的 intro 字形底部到计数条顶部的 23px 间距对齐
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '已经选好这些标签',
                      style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${_selected.length}',
                          style: uiSans(size: 18, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.25),
                        ),
                        TextSpan(
                          text: ' / 5',
                          style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (var gi = 0; gi < _groups.length; gi++) ...[
              // .onboard-count-row 的 margin-bottom:4 与 .tag-group 的 margin-top:18 折叠为 18
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(_groups[gi].$1, style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.5)),
                  const Spacer(),
                  Text(_groups[gi].$2, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in _groups[gi].$3)
                    FilterPill(
                      tag,
                      selectable: true,
                      active: _selected.contains(tag),
                      onTap: () => _toggle(tag),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            const FieldLabel('此刻的状态'),
            // .field gap 7 + .textarea margin-top 1
            const SizedBox(height: 8),
            UniTextField(
              controller: _status,
              hint: '比如：今晚想沿西湖跑 5 公里，有人一起吗？',
              minLines: 3,
              maxLines: 5,
              maxLength: 50,
            ),
            const SizedBox(height: 7),
            Text('一句话就够，之后随时可以改。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: UniButton(
                '进广场看看',
                block: true,
                trailingIcon: 'arrow-right-outline',
                onTap: _next,
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '三个标签就能开始，之后还能慢慢补充。',
                style: uiSans(size: 12, color: c.muted, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(Color color) => Container(
        height: 5,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
      );
}
