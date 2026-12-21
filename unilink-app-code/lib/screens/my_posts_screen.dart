import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MyPostsScreen extends StatelessWidget {
  const MyPostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '我的动态', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text('8 条动态，记录着最近的你。这里只展示最近的 3 条。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            _card(
              context,
              tags: [('公开', c.sunSoftInk)],
              time: '2 小时前',
              text: '今晚想沿西湖跑 5 公里，找几个零基础也不怕慢的搭子。',
              foot: '12 赞 · 3 条评论',
            ),
            const SizedBox(height: 18),
            _card(
              context,
              tags: [('仅好友', c.primarySoftInk)],
              time: '昨天 22:10',
              text: '拍完最后一组照片，沿着湖走回去。晚风很轻，决定今晚临时加一场慢跑。',
              note: '仅好友可见 · 3 位好友点了赞',
              foot: '3 赞 · 1 条评论',
            ),
            const SizedBox(height: 18),
            _card(
              context,
              tags: [('私密', c.muted), ('已过期', c.coralInk)],
              time: '5 天前',
              text: '写给自己：不要急着把每件事都做好。',
              note: '已过期 · 现在只有你自己能看到这条动态。',
              foot: '仅自己可见',
              expired: true,
            ),
            const SizedBox(height: 18),
            Center(child: Text('再往前的动态，都收在时光里了。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {
    required List<(String, Color)> tags,
    required String time,
    required String text,
    String? note,
    required String foot,
    bool expired = false,
  }) {
    final c = context.c;
    return UniCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final t in tags)
                      Text(t.$1, style: uiSans(size: 12, weight: FontWeight.w600, color: t.$2, height: 1.5)),
                    Text(time, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => showUniToast(context, '删除前会再确认一次；这里先保留这条动态。'),
                child: SizedBox(
                  height: 28,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon('trash-outline', size: 17, color: c.muted),
                        const SizedBox(width: 4),
                        Text('删除', style: uiSans(size: 12, color: c.muted, height: 1.4)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(text, style: uiSans(size: 16, color: expired ? c.muted : c.ink, height: 1.75)),
          if (note != null) ...[
            const SizedBox(height: 12),
            Text(note, style: uiSans(size: 12, color: c.muted, height: 1.6)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(foot, style: uiSans(size: 12, color: c.muted, height: 1.5))),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).pushNamed('/post-detail'),
                child: SizedBox(
                  height: 28,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('查看详情', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                      AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
