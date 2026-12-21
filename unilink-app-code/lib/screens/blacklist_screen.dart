import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class BlacklistScreen extends StatefulWidget {
  const BlacklistScreen({super.key});
  @override
  State<BlacklistScreen> createState() => _BlacklistScreenState();
}

class _BlacklistScreenState extends State<BlacklistScreen> {
  final List<(String, String, String, String)> _blocked = [
    ('远山', '山', 'indigo', '男 · 32 · 拉黑于 11 月 28 日'),
    ('周周', '周', 'rose', '女 · 26 · 拉黑于 10 月 12 日'),
  ];

  void _confirm(String name) {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '解除对 $name 的拉黑？',
            subtitle: '解除后，对方会重新出现在广场和搜索里，也可以再给你发消息。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(child: UniButton('先不解除', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('解除拉黑', onTap: () {
                  Navigator.of(context).pop();
                  setState(() => _blocked.removeWhere((e) => e.$1 == name));
                  showUniToast(context, '已解除对$name的拉黑。');
                }),
              ),
            ],
          ),
        ],
      ),
    );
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
            TopNav(title: '黑名单', onBack: () => Navigator.of(context).pushReplacementNamed('/settings')),
            NoticeBox(
              icon: 'shield-check-outline',
              child: Text.rich(
                TextSpan(
                  style: uiSans(size: 13, color: c.ink2, height: 1.65),
                  children: [
                    TextSpan(text: '保护你的边界。', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.65)),
                    const TextSpan(text: ' 被拉黑的人不会出现在广场、推荐和搜索里，也无法再给你发消息。'),
                  ],
                ),
              ),
            ),
            SectionTitle(
              '已拉黑的人',
              trailing: Text('${_blocked.length} 位', style: uiSans(size: 13, color: c.muted, height: 1.6)),
            ),
            if (_blocked.isNotEmpty)
              UniListCard(
                children: [
                  for (final b in _blocked)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 13, 12),
                      child: Row(
                        children: [
                          Avatar(b.$2, tone: b.$3, size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.$1, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                                const SizedBox(height: 2),
                                Text(b.$4, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                              ],
                            ),
                          ),
                          UniButton(
                            '解除拉黑',
                            kind: UniButtonKind.secondary,
                            small: true,
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                            onTap: () => _confirm(b.$1),
                          ),
                        ],
                      ),
                    ),
                ],
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.lineStrong),
                ),
                child: Column(
                  children: [
                    AppIcon('shield-check-outline', size: 34, color: c.sage),
                    const SizedBox(height: 6),
                    Text('黑名单为空', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.7)),
                    const SizedBox(height: 2),
                    Text('没有需要挡在门外的人，会客厅很清爽。', textAlign: TextAlign.center, style: uiSans(size: 14, color: c.muted, height: 1.7)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
