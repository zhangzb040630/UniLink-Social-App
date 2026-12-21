import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FriendPickerScreen extends StatefulWidget {
  const FriendPickerScreen({super.key});
  @override
  State<FriendPickerScreen> createState() => _FriendPickerScreenState();
}

class _FriendPickerScreenState extends State<FriendPickerScreen> {
  final _search = TextEditingController();
  final Set<String> _picked = {'陈野', '周姨'};
  static const _friends = [
    ('陈野', '野', 'sun', '自由摄影师 · 夜跑 / 摄影'),
    ('周姨', '周', 'coral', '退休 · 逛早市 / 手机摄影'),
    ('阿禾', '禾', 'sage', '电商运营 · Citywalk / 羽毛球'),
    ('阿哲', '哲', 'indigo', '产品设计师 · Citywalk / 摄影'),
    ('小满', '满', 'sage', '浙大 · 桌游 / 二手书'),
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
    final list = _friends.where((f) => q.isEmpty || f.$1.toLowerCase().contains(q) || f.$4.toLowerCase().contains(q)).toList();
    return UniScaffold(
      homeBar: false,
      bottom: Container(
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
        padding: const EdgeInsets.only(top: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 50,
                child: UniButton(
                  '确定（已选 ${_picked.length} 位）',
                  block: true,
                  trailingIcon: 'check-outline',
                  disabled: _picked.isEmpty,
                  onTap: () {
                    showUniToast(context, '已选 ${_picked.length} 位好友可以看到这条动态。');
                    Navigator.of(context).pushReplacementNamed('/publish');
                  },
                ),
              ),
            ),
            const HomeBar(),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '选择好友', onBack: () => Navigator.of(context).pushReplacementNamed('/publish')),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('选中的好友才可以看到这条动态。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: UniTextField(controller: _search, hint: '搜昵称、学校或标签', prefixIcon: 'search-outline', onChanged: (_) => setState(() {})),
            ),
            if (list.isNotEmpty)
              UniListCard(
                children: [
                  for (final f in list)
                    InkWell(
                      onTap: () => setState(() {
                        if (_picked.contains(f.$1)) _picked.remove(f.$1);
                        else _picked.add(f.$1);
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 68),
                          child: Row(
                            children: [
                              Container(
                                width: 23,
                                height: 23,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _picked.contains(f.$1) ? c.primary : c.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _picked.contains(f.$1) ? c.primary : c.lineStrong, width: 1.5),
                                ),
                                child: _picked.contains(f.$1) ? AppIcon('check-outline', size: 16, color: c.primaryInk) : null,
                              ),
                              const SizedBox(width: 9),
                              Avatar(f.$2, tone: f.$3, size: 40),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(f.$1, style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                                    const SizedBox(height: 2),
                                    Text(f.$4, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
          ],
        ),
      ),
    );
  }
}
