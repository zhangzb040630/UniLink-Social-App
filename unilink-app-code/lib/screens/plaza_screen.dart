import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class _PersonData {
  final String name, avatar, tone, facts, status, same, link, linkText;
  final List<String> tags;
  final bool isProfile;
  const _PersonData(this.name, this.avatar, this.tone, this.facts, this.status, this.tags, this.same, this.linkText, this.link, this.isProfile);
}

class PlazaScreen extends StatefulWidget {
  const PlazaScreen({super.key});
  @override
  State<PlazaScreen> createState() => _PlazaScreenState();
}

class _PlazaScreenState extends State<PlazaScreen> {
  int _tab = 0;
  final Set<String> _sentFriends = {};

  static const _people = [
    _PersonData('陈野', '野', 'sun', '男 · 24 · 杭州 · 自由摄影师', '今晚西湖边，5 公里慢跑，等等新手。', ['#夜跑', '#摄影', '#零基础友好'], '你们有 2 个同频标签', '去看看他', '/profile', true),
    _PersonData('周姨', '周', 'coral', '女 · 58 · 杭州 · 退休', '周六想逛早市，慢慢走，不赶时间。', ['#逛早市', '#手机摄影', '#周末散步'], '同城 · 1 个同频标签', '去看看她', '', false),
    _PersonData('阿哲', '哲', 'indigo', '男 · 27 · 杭州 · 产品设计师', '周日下午去运河边走走，缺个会拍照的搭子。', ['#Citywalk', '#手冲咖啡', '#羽毛球'], '你们都爱周末出去走走', '去看看他', '', false),
    _PersonData('小满', '满', 'sage', '女 · 19 · 杭州 · 浙大 大二', '考完试了，想组个桌游局。', ['#桌游', '#二手书', '#猫'], '你们都想找周末搭子', '去看看她', '', false),
  ];

  void _openFilter() {
    showUniSheet(context, const _FilterSheet());
  }

  void _openAdd() {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '想添点什么？',
            subtitle: '发一条动态，或者发起一个小局。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              Expanded(
                child: _AddOption(
                  title: '发帖子',
                  desc: '说说此刻，配张图',
                  icon: 'pencil-outline',
                  iconBg: c.primarySoft,
                  iconFg: c.primarySoftInk,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamed('/publish');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AddOption(
                  title: '创建队伍',
                  desc: '约一件想做的事',
                  icon: 'users-outline',
                  iconBg: c.sunSoft,
                  iconFg: c.sunSoftInk,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushNamed('/create-team');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openFriend(String name) {
    final ctrl = TextEditingController();
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '和 $name 打个招呼',
            subtitle: '写一句想认识的理由，不写也可以。',
            onClose: () => Navigator.of(context).pop(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldLabel('验证语', hint: '· 选填，最多 100 字'),
              const SizedBox(height: 7),
              UniTextField(
                controller: ctrl,
                hint: '比如：我也在学摄影，周日想一起去运河边走走。',
                maxLines: 4,
                maxLength: 100,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton(
                  '发送申请',
                  onTap: () {
                    Navigator.of(context).pop();
                    setState(() => _sentFriends.add(name));
                    showUniToast(context, '好友申请已发给$name。');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MainScaffold(
      active: 'plaza',
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 86),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  kicker: '日光会客厅 · 广场',
                  title: '今天，想认识谁？',
                  trailing: IconCircleButton(
                    'search-outline',
                    onTap: () => Navigator.of(context).pushNamed('/search'),
                  ),
                ),
                _PlazaHello(),
                const SizedBox(height: 2),
                SegmentedTabs(
                  labels: const ['逛资料卡', '看动态'],
                  selected: _tab,
                  onChanged: (v) => setState(() => _tab = v),
                ),
                const SizedBox(height: 10),
                if (_tab == 0) _peopleTab(c) else _feedTab(c),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 14,
            child: Material(
              color: c.primary,
              shape: const CircleBorder(),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _openAdd,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: const Color(0x38201F48), blurRadius: 22, offset: const Offset(0, 8)),
                      ...c.buttonEdge,
                    ],
                  ),
                  child: Center(child: AppIcon('plus-outline', size: 26, color: c.primaryInk)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _peopleTab(UniColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill('筛选', icon: 'filter-outline', active: true, onTap: _openFilter),
              const SizedBox(width: 8),
              FilterPill('杭州', onTap: _openFilter),
              const SizedBox(width: 8),
              FilterPill('今晚有空', onTap: _openFilter),
              const SizedBox(width: 8),
              FilterPill('零基础友好', onTap: _openFilter),
              const SizedBox(width: 8),
              FilterPill('只看同频', onTap: _openFilter),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < _people.length; i++) ...[
          if (i == 0) const SizedBox(height: 10) else const SizedBox(height: 27),
          _personCard(context, _people[i], i),
        ],
        const SizedBox(height: 18),
        Center(
          child: Text('广场慢慢逛，下面还有新朋友。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
        ),
      ],
    );
  }

  Widget _personCard(BuildContext context, _PersonData p, int i) {
    final c = context.c;
    final sent = _sentFriends.contains(p.name);
    return StickyCard(
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 15),
      variant: i,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(p.avatar, tone: p.tone, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: uiSerif(
                        size: 22,
                        weight: FontWeight.w800,
                        color: c.ink,
                        height: 1.3,
                        letterSpacing: -0.44,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(p.facts, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(4, -3),
                child: IconCircleButton(
                  sent ? 'check-outline' : 'user-plus-outline',
                  size: 44,
                  color: sent ? c.sageInk : c.primarySoftInk,
                  background: sent ? c.sageSoft : c.primarySoft,
                  borderColor: Colors.transparent,
                  onTap: sent ? null : () => _openFriend(p.name),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(p.status, style: uiSans(size: 16, color: c.ink, height: 1.65, letterSpacing: -0.08)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var k = 0; k < p.tags.length; k++)
                UniTag(
                  p.tags[k],
                  kind: k == 0
                      ? UniTagKind.solidPrimary
                      : k == p.tags.length - 1
                          ? UniTagKind.sun
                          : UniTagKind.neutral,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(p.same, style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  if (p.isProfile) Navigator.of(context).pushNamed(p.link);
                  else showUniToast(context, '${p.name}的主页会在完整版本里展开。');
                },
                child: SizedBox(
                  height: 44,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        p.linkText,
                        style: uiSans(
                          size: 13,
                          weight: FontWeight.w700,
                          color: c.primarySoftInk,
                          height: 1.4,
                        ),
                      ),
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

  Widget _feedTab(UniColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text('大家刚刚在广场上说了这些。', style: uiSans(size: 13, color: c.muted, height: 1.5)),
        FeedPostCard(
          avatarLabel: '周',
          avatarTone: 'coral',
          name: '周姨',
          meta: '2 小时前 · 公开',
          tag: '逛早市',
          tagKind: UniTagKind.sun,
          text: '早市买到了很甜的番茄，顺便拍了几张摊位的颜色。周六早市小分队还差 2 个人，慢慢走，不赶时间。',
          mediaKind: 'market',
          sideKind1: 'green',
          sideKind2: 'cream',
          likes: 26,
          comments: 8,
          saves: 12,
          onImageTap: () => Navigator.of(context).pushNamed('/image-viewer'),
        ),
        FeedPostCard(
          avatarLabel: '哲',
          avatarTone: 'indigo',
          name: '阿哲',
          meta: '昨天 18:40 · 公开',
          tag: 'Citywalk',
          text: '周日下午的运河边，光线刚好。有人想一起走走、顺便互拍几张吗？我带了相机，也可以教你。',
          mediaKind: 'lake',
          sideKind1: 'photo',
          sideKind2: 'sunset',
          likes: 18,
          comments: 5,
          saves: 7,
          onImageTap: () => Navigator.of(context).pushNamed('/image-viewer'),
          onComment: () => showUniToast(context, '评论区在完整版本里展开，也可以先点第一条动态看看。'),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text('先看到这里，去发一条你自己的吧。', style: uiSans(size: 12, color: c.muted, height: 1.6)),
        ),
      ],
    );
  }
}

class _PlazaHello extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: c.shadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -46,
            right: -30,
            child: Container(
              width: 154,
              height: 154,
              decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            top: -10,
            right: 14,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: c.sunLine, width: 1.5),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(
                      'TODAY AT THE PLAZA',
                      style: uiSans(
                        size: 12,
                        weight: FontWeight.w700,
                        color: c.primaryInk.withValues(alpha: 0.9),
                        height: 1.5,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 232),
                  child: Text(
                    '把想做的事说出来，\n同频的人会举手。',
                    style: uiSerif(
                      size: 20,
                      weight: FontWeight.w800,
                      color: c.primaryInk,
                      height: 1.48,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddOption extends StatelessWidget {
  final String title, desc, icon;
  final Color iconBg, iconFg;
  final VoidCallback onTap;
  const _AddOption({required this.title, required this.desc, required this.icon, required this.iconBg, required this.iconFg, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 142,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
                    child: AppIcon(icon, size: 23, color: iconFg),
                  ),
                  const SizedBox(height: 12),
                  Text(title, style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.4)),
                  const SizedBox(height: 3),
                  Text(desc, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                ],
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: AppIcon('arrow-right-outline', size: 17, color: c.primarySoftInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  final Set<String> _selected = {};
  final _city = TextEditingController(text: '杭州');
  final _job = TextEditingController();

  @override
  void dispose() {
    _city.dispose();
    _job.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        UniSheetHeader(
          title: '想遇见什么样的人？',
          subtitle: '选几项就好，也可以都不选。',
          onClose: () => Navigator.of(context).pop(),
        ),
        _group(context, '兴趣 / 需求', _selected.isEmpty ? '不限' : '${_selected.length} 项', [
          '夜跑', '摄影', '逛早市', '手机摄影', 'Citywalk', '桌游', '太极入门',
        ]),
        const SizedBox(height: 17),
        _group(context, '年龄段', '可多选', ['18–25', '26–35', '36–50', '51+']),
        const SizedBox(height: 17),
        Row(
          children: [
            Text('城市 / 学校或职业', style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.5)),
            const Spacer(),
            Text('选填', style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('城市'),
            const SizedBox(height: 6),
            UniTextField(controller: _city, hint: '比如：杭州'),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('学校或职业关键词'),
            const SizedBox(height: 6),
            UniTextField(controller: _job, hint: '比如：中国美院、摄影'),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: UniButton(
                '重置',
                kind: UniButtonKind.secondary,
                onTap: () => setState(() {
                  _selected.clear();
                  _city.text = '杭州';
                  _job.clear();
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniButton(
                '看看这些人',
                onTap: () {
                  Navigator.of(context).pop();
                  showUniToast(context, '已按新的筛选条件整理广场。');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _group(BuildContext context, String label, String hint, List<String> options) {
    final c = context.c;
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.5)),
            const Spacer(),
            Text(hint, style: uiSans(size: 12, color: c.muted, height: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                FilterPill(
                  option,
                  selectable: true,
                  active: _selected.contains(option),
                  onTap: () => setState(() {
                    if (_selected.contains(option)) _selected.remove(option);
                    else _selected.add(option);
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
