import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/admin_ui.dart';

class _Post {
  final String id, author, avatar, tone, title, tags, visibility, time, thumb;
  String status;
  _Post(this.id, this.author, this.avatar, this.tone, this.title, this.tags, this.visibility, this.time, this.thumb, this.status);
}

class AdminPostsScreen extends StatefulWidget {
  const AdminPostsScreen({super.key});
  @override
  State<AdminPostsScreen> createState() => _AdminPostsScreenState();
}

class _AdminPostsScreenState extends State<AdminPostsScreen> {
  final _search = TextEditingController();
  final List<_Post> _posts = [
    _Post('P-2041', '陈野', '野', 'sun', '今晚想沿西湖跑 5 公里，找几个零基础也不怕慢的搭子。', '#夜跑 · #零基础友好', '公开', '今天 20:12', '', '展示中'),
    _Post('P-2039', '周姨', '周', 'coral', '早市买到了很甜的番茄，顺便拍了几张摊位的颜色。', '#逛早市 · #手机摄影', '仅好友', '今天 18:54', 'orange', '展示中'),
    _Post('P-2036', '阿哲', '哲', 'blue', '周日下午的运河边，光线刚好。有人想一起走走吗？', '#Citywalk · #摄影', '公开', '今天 16:20', 'blue', '展示中'),
    _Post('P-2031', '小满', '满', 'sage', '求推荐一家适合自习的咖啡店，最好有靠窗的位置。', '#咖啡 · #自习', '公开', '昨天 09:42', 'green', '展示中'),
    _Post('P-2028', '阿禾', '禾', 'sage', '周末想去看羽毛球比赛，有人一起吗？', '#羽毛球 · #周末', '公开', '昨天 11:06', 'green', '已下架'),
    _Post('P-2019', '远山', '山', 'blue', '靠谱代购，私聊我。', '#代购 · 已被举报', '公开', '12-15 21:17', 'orange', '已下架'),
    _Post('P-2014', '林野', '林', 'blue', '今晚的月亮很圆，可惜手机拍不出来。', '#月亮 · #随手拍', '私密', '12-15 20:36', 'blue', '展示中'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _takedown(_Post p) async {
    final ok = await showAdminConfirm(
      context,
      eyebrow: '动态管理 / 下架',
      title: '下架这条动态？',
      sub: '下架后，这条动态会在 App 端立即不可见；作者的「我的动态」会保留一条已下架提示。',
      confirmLabel: '下架动态',
    );
    if (ok && mounted) {
      setState(() => p.status = '已下架');
      showAdminToast(context, '已下架 ${p.id}。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _search.text.trim().toLowerCase();
    final list = _posts.where((p) => q.isEmpty || p.author.toLowerCase().contains(q) || p.title.toLowerCase().contains(q) || p.tags.toLowerCase().contains(q) || p.id.toLowerCase().contains(q)).toList();
    final rows = list.map((p) {
      final live = p.status == '展示中';
      return [
        Text(p.id, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          children: [
            AdminAvatar(p.avatar, tone: p.tone),
            const SizedBox(width: 9),
            Flexible(child: Text(p.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55))),
          ],
        ),
        Row(
          children: [
            _PostThumb(variant: p.thumb),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink, height: 1.55)),
                  const SizedBox(height: 2),
                  Text(p.tags, maxLines: 1, overflow: TextOverflow.ellipsis, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
        AdminTagChip(p.visibility, tone: p.visibility == '公开' ? 'sage' : p.visibility == '仅好友' ? 'blue' : 'neutral'),
        AdminStatusPill(p.status, tone: live ? 'ok' : 'neutral'),
        Text(p.time, style: uiSans(size: 12, color: c.muted, height: 1.55)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminButton('查看', kind: AdminButtonKind.ghost, small: true, onTap: () => showAdminToast(context, live ? '动态预览会在完整版本里展开。' : '这是一条已下架的动态，记录只读。')),
            if (live) ...[
              const SizedBox(width: 6),
              AdminButton('下架', kind: AdminButtonKind.dangerSoft, small: true, onTap: () => _takedown(p)),
            ],
          ],
        ),
      ];
    }).toList();

    return AdminShell(
      active: '/posts',
      crumb: '动态管理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHead(
            eyebrow: 'CONTENT · 让分享停在合适的地方',
            title: '动态管理',
            sub: '看看正在被展示的内容，需要时再下架。下架后的动态会在 App 端立即不可见。',
          ),
          AdminPanel(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                  child: Row(
                    children: [
                      AdminSearchField(controller: _search, hint: '搜作者或内容', onChanged: (_) => setState(() {})),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          style: uiSans(size: 12, color: c.muted, height: 1.5),
                          children: [
                            const TextSpan(text: '共 8,912 条动态 · 最近更新 '),
                            TextSpan(text: '${list.length}', style: uiSans(size: 12, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
                            const TextSpan(text: ' 条'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                AdminTable(
                  columns: const [
                    AdminCol('动态编号', flex: 112),
                    AdminCol('作者', flex: 125),
                    AdminCol('内容摘要', flex: 357),
                    AdminCol('可见性', flex: 107),
                    AdminCol('状态', flex: 121),
                    AdminCol('发布时间', flex: 136),
                    AdminCol('操作', flex: 176, right: true),
                  ],
                  rows: rows,
                  empty: _empty(context, '没有找到相关动态', '换个作者或关键词试试。'),
                ),
                AdminTableFoot(
                  left: Text('共 8,912 条动态 · 当前显示 ${list.length} 条'),
                  right: const Text('下架记录会同步到作者的「我的动态」'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostThumb extends StatelessWidget {
  final String variant;
  const _PostThumb({this.variant = ''});
  @override
  Widget build(BuildContext context) {
    Color bg = context.c.sunSoft;
    Color hill = context.c.sage;
    if (variant == 'orange') {
      bg = const Color(0xFFF8DFC2);
      hill = const Color(0xFFBC6847);
    } else if (variant == 'blue') {
      bg = const Color(0xFFDFE7FB);
      hill = const Color(0xFF4770DA);
    } else if (variant == 'green') {
      bg = const Color(0xFFE0F0E7);
      hill = const Color(0xFF478A70);
    }
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
      child: Stack(
        children: [
          Positioned(top: -9, right: -9, child: Container(width: 30, height: 30, decoration: const BoxDecoration(color: Color(0xE6FFD34E), shape: BoxShape.circle))),
          Positioned(
            left: 3,
            right: 3,
            bottom: 5,
            height: 14,
            child: ClipPath(
              clipper: _HillClipper(),
              child: ColoredBox(color: hill),
            ),
          ),
        ],
      ),
    );
  }
}

class _HillClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, size.height)
    ..lineTo(0, size.height * 0.25)
    ..lineTo(size.width * 0.22, size.height * 0.48)
    ..lineTo(size.width * 0.42, size.height * 0.1)
    ..lineTo(size.width * 0.61, size.height * 0.41)
    ..lineTo(size.width * 0.8, size.height * 0.19)
    ..lineTo(size.width, size.height * 0.46)
    ..lineTo(size.width, size.height)
    ..close();
  @override
  bool shouldReclip(covariant _HillClipper oldClipper) => false;
}

Widget _empty(BuildContext context, String title, String sub) {
  final c = context.c;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 38),
    child: Column(
      children: [
        Text(title, style: uiSerif(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.7)),
        Text(sub, style: uiSans(size: 13, color: c.muted, height: 1.7)),
      ],
    ),
  );
}
