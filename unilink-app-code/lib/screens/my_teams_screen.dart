import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/collection_widgets.dart';

class MyTeamsScreen extends StatefulWidget {
  const MyTeamsScreen({super.key});
  @override
  State<MyTeamsScreen> createState() => _MyTeamsScreenState();
}

class _MyTeamsScreenState extends State<MyTeamsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '我的队伍', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text('你发起和加入的小局，都在这里慢慢攒着。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            SegmentedTabs(
              labels: const ['我创建的', '我加入的'],
              counts: const [1, 1],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            const SizedBox(height: 16),
            if (_tab == 0) _created(context) else _joined(context),
          ],
        ),
      ),
    );
  }

  Widget _created(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        SavedTeamCard(
          thumb: '花',
          title: '周末拍花小队',
          meta: '周日 09:30 · 太子湾公园',
          tags: const [
            UniTag('招募中', kind: UniTagKind.sun),
            UniTag('4 / 6 人'),
          ],
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).pushNamed('/edit-team'),
                child: SizedBox(
                  height: 44,
                  child: Center(child: Text('编辑', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4))),
                ),
              ),
              UniButton(
                '审批 1',
                small: true,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                onTap: () => Navigator.of(context).pushNamed('/team-approvals'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(
                child: Text('想发起新的小局？去广场点右下角的「＋」。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).pushReplacementNamed('/plaza'),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      Text('去广场', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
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

  Widget _joined(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        SavedTeamCard(
          thumb: '散',
          title: '晨间散步小队',
          meta: '周六 07:30 · 河滨公园 3 号门',
          tags: const [
            UniTag('已加入', kind: UniTagKind.sage),
            UniTag('4 / 8 人'),
          ],
          trailing: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => showUniToast(context, '「晨间散步小队」的群聊会在下一批展开。'),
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
        ),
        const SizedBox(height: 16),
        Center(child: Text('已结束的队伍会自动从「我的队伍」里收起。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
      ],
    );
  }
}
