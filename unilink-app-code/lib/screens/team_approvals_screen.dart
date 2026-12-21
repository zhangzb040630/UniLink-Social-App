import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TeamApprovalsScreen extends StatefulWidget {
  const TeamApprovalsScreen({super.key});
  @override
  State<TeamApprovalsScreen> createState() => _TeamApprovalsScreenState();
}

class _TeamApprovalsScreenState extends State<TeamApprovalsScreen> {
  bool _pending = true;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '审批申请', onBack: () => Navigator.of(context).pushReplacementNamed('/my-teams')),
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
                    child: Text('花', style: uiSerif(size: 20, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1)),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('周末拍花小队', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                      const SizedBox(height: 2),
                      Text('我创建的 · 招募中 · ${_pending ? 1 : 0} 份待处理', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('看看答案，再决定要不要一起。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            if (_pending)
              UniCard(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Avatar('舟', tone: 'coral', size: 44),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('小舟', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                              const SizedBox(height: 2),
                              Text('女 · 22 · 杭州 · 摄影新手', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                            ],
                          ),
                        ),
                        Text('2 小时前', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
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
                          const SizedBox(height: 3),
                          Text('“你最近在拍什么？”', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.6)),
                          const SizedBox(height: 6),
                          Text('最近都在拍路边的花，还不太会用光，但很愿意学。周日早上有空，可以早点到。', style: uiSans(size: 14, color: c.ink, height: 1.72)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: UniButton(
                            '婉拒',
                            kind: UniButtonKind.secondary,
                            small: true,
                            onTap: () {
                              setState(() => _pending = false);
                              showUniToast(context, '已婉拒小舟的入队申请。');
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: UniButton(
                            '同意入队',
                            small: true,
                            onTap: () {
                              setState(() => _pending = false);
                              showUniToast(context, '已同意小舟入队。');
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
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
                    const SizedBox(height: 7),
                    UniButton('回我的队伍', kind: UniButtonKind.secondary, small: true, onTap: () => Navigator.of(context).pushReplacementNamed('/my-teams')),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Center(child: Text('同意后，对方会收到通知并出现在成员里。', style: uiSans(size: 12, color: c.muted, height: 1.65))),
          ],
        ),
      ),
    );
  }
}
