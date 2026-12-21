import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TagUsersScreen extends StatefulWidget {
  const TagUsersScreen({super.key});
  @override
  State<TagUsersScreen> createState() => _TagUsersScreenState();
}

class _TagUsersScreenState extends State<TagUsersScreen> {
  final Set<String> _sent = {};
  static const _people = [
    ('陈野', '野', 'sun', '男 · 24 · 杭州 · 自由摄影师', '“周末去运河边扫街，缺个会拍照的搭子。”', ['#摄影', '#夜跑', '#零基础友好']),
    ('周姨', '周', 'coral', '女 · 58 · 杭州 · 退休', '“最近在学手机摄影，想找人一起拍早市。”', ['#摄影', '#手机摄影', '#逛早市']),
    ('阿哲', '哲', 'indigo', '男 · 27 · 杭州 · 产品设计师', '“周末带相机去运河边，边走边拍。”', ['#摄影', '#Citywalk', '#手冲咖啡']),
    ('小满', '满', 'sage', '女 · 19 · 杭州 · 浙大 大二', '“喜欢拍校园里的猫和树，也在学构图。”', ['#摄影', '#桌游', '#二手书']),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '标签', onBack: () => Navigator.of(context).pushReplacementNamed('/search')),
            Container(
              margin: const EdgeInsets.only(top: 2, bottom: 11),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(24)),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.sun, borderRadius: BorderRadius.circular(18)),
                    child: Text('#', style: uiSerif(size: 28, weight: FontWeight.w800, color: c.sunInk, height: 1)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('摄影', style: uiSerif(size: 28, weight: FontWeight.w800, color: c.ink, height: 1.25, letterSpacing: -0.56)),
                      const SizedBox(height: 3),
                      Text('23 位正在用这个标签的人', style: uiSans(size: 13, color: c.ink2, height: 1.5)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text('喜欢用镜头记下日常的人，都在这里。', style: uiSans(size: 13, color: c.muted, height: 1.65)),
            ),
            for (var i = 0; i < _people.length; i++) ...[
              if (i > 0) const SizedBox(height: 24),
              _card(context, _people[i], i),
            ],
            const SizedBox(height: 18),
            Center(child: Text('这些人都用了 #摄影。想认识谁，就轻轻举个手。', style: uiSans(size: 12, color: c.muted, height: 1.6))),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, (String, String, String, String, String, List<String>) p, int i) {
    final c = context.c;
    final sent = _sent.contains(p.$1);
    return UniCard(
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 15),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(p.$2, tone: p.$3, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.$1, style: uiSerif(size: 22, weight: FontWeight.w800, color: c.ink, height: 1.3, letterSpacing: -0.44)),
                    const SizedBox(height: 3),
                    Text(p.$4, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(4, -3),
                child: IconCircleButton(
                  sent ? 'check-outline' : 'user-plus-outline',
                  background: sent ? c.sageSoft : c.primarySoft,
                  borderColor: Colors.transparent,
                  color: sent ? c.sageInk : c.primarySoftInk,
                  onTap: sent ? null : () => showFriendRequestSheet(context, p.$1, hint: '比如：看到你也喜欢摄影，周末一起去运河边走走？', onSent: () => setState(() => _sent.add(p.$1))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 设计稿里这句在 312px 卡内是一行；静态字重比浏览器变量字体略宽，收一点字距避免多换一行。
          Text(p.$5, style: uiSans(size: 16, color: c.ink, height: 1.65, letterSpacing: -0.8)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var k = 0; k < p.$6.length; k++)
                UniTag(p.$6[k], kind: k == 0 ? UniTagKind.solidPrimary : k == 2 ? UniTagKind.sun : UniTagKind.neutral),
            ],
          ),
        ],
      ),
    );
  }
}
