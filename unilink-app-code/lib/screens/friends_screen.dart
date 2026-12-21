import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class _FriendData {
  final String avatar, tone, name, sub;
  final bool online;
  const _FriendData(this.avatar, this.tone, this.name, this.sub, this.online);
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _search = TextEditingController();
  static const _friends = [
    _FriendData('野', 'sun', '陈野', '自由摄影师 · 夜跑 / 摄影', true),
    _FriendData('周', 'coral', '周姨', '退休 · 逛早市 / 手机摄影', true),
    _FriendData('禾', 'sage', '阿禾', '电商运营 · Citywalk / 羽毛球', false),
    _FriendData('哲', 'indigo', '阿哲', '产品设计师 · Citywalk / 摄影', false),
    _FriendData('满', 'sage', '小满', '浙大 · 桌游 / 二手书', true),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _search.text.trim().toLowerCase();
    final list = _friends.where((f) => q.isEmpty || f.name.toLowerCase().contains(q) || f.sub.toLowerCase().contains(q)).toList();
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '好友', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UniTextField(
                controller: _search,
                hint: '搜昵称、学校或标签',
                prefixIcon: 'search-outline',
                onChanged: (_) => setState(() {}),
              ),
            ),
            Material(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.of(context).pushNamed('/friend-requests'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 68),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(13)),
                        child: AppIcon('user-check-outline', size: 21, color: c.primarySoftInk),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('好友申请', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                            const SizedBox(height: 2),
                            Text('2 条新申请，等你回应', style: uiSans(size: 12, color: c.primarySoftInk, height: 1.5)),
                          ],
                        ),
                      ),
                      Container(
                        constraints: const BoxConstraints(minWidth: 22),
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.coral, borderRadius: BorderRadius.circular(999)),
                        child: Text('2', style: uiSans(size: 12, weight: FontWeight.w800, color: c.sunInk, height: 1)),
                      ),
                      const SizedBox(width: 6),
                      AppIcon('chevron-right-outline', size: 20, color: c.primarySoftInk),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SectionTitle('我的好友', trailing: Text('12 位', style: uiSans(size: 13, color: c.muted, height: 1.6))),
            if (list.isNotEmpty)
              UniListCard(
                children: [
                  for (final f in list) _friendRow(context, f),
                ],
              )
            else
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: c.lineStrong)),
                child: Text('没有找到这位朋友，换个关键词试试。', textAlign: TextAlign.center, style: uiSans(size: 13, color: c.muted, height: 1.6)),
              ),
            const SizedBox(height: 18),
            Center(child: Text('点头像可以看看主页。聊得来，再慢慢熟悉。', style: uiSans(size: 12, color: c.muted, height: 1.65))),
          ],
        ),
      ),
    );
  }

  Widget _friendRow(BuildContext context, _FriendData f) {
    final c = context.c;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (f.name == '陈野') Navigator.of(context).pushNamed('/profile');
                else showUniToast(context, '${f.name}的主页会在完整版本里展开。');
              },
              child: Row(
                children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(
                    children: [
                      Avatar(f.avatar, tone: f.tone, size: 40),
                      if (f.online)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: c.sage,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: c.surface, spreadRadius: 2)],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.name, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                        const SizedBox(height: 2),
                        Text(f.sub, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              if (f.name == '陈野') Navigator.of(context).pushNamed('/chat');
              else showUniToast(context, '和${f.name}的聊天会在下一批展开。');
            },
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Center(child: Text('发消息', style: uiSans(size: 12, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4))),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
