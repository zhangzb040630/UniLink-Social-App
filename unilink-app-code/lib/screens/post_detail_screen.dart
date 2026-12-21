import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class _CommentData {
  final String avatar, tone, name, time, text;
  const _CommentData(this.avatar, this.tone, this.name, this.time, this.text);
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key});
  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_CommentData> _comments = [
    const _CommentData('野', 'sage', '林野', '1 小时前', '周六几点集合呀？我也想去，零基础可以吗？'),
    const _CommentData('哲', 'indigo', '阿哲', '40 分钟前', '照片里的光影真好看，周六见。'),
  ];
  bool _liked = false;
  bool _saved = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _comments.add(_CommentData('野', 'sage', '林野', '刚刚', text));
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      bottom: Container(
        padding: const EdgeInsets.fromLTRB(16, 9, 16, 7),
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: UniTextField(
                  controller: _input,
                  hint: '说点什么…',
                  maxLength: 300,
                  borderRadius: 24,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _input.text.trim().isNotEmpty ? _send : null,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle, boxShadow: c.buttonEdge),
                child: AppIcon('send-outline', size: 22, color: c.primaryInk),
              ),
            ),
          ],
        ),
      ),
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '动态详情', onBack: () => Navigator.of(context).pushReplacementNamed('/plaza')),
            Row(
              children: [
                const Avatar('周', tone: 'coral', size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('周姨', style: uiSans(size: 16, weight: FontWeight.w600, color: c.ink, height: 1.45)),
                      Text('2 小时前 · 公开', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
                IconCircleButton('dots-outline', onTap: () => showUniToast(context, '动态的更多操作会在完整版本里展开。')),
              ],
            ),
            const SizedBox(height: 14),
            Text('早市买到了很甜的番茄，顺便拍了几张摊位的颜色。周六早市小分队还差 2 个人，慢慢走，不赶时间。', style: uiSans(size: 16, color: c.ink, height: 1.78)),
            const SizedBox(height: 16),
            SizedBox(
              height: 204,
              child: Row(
                children: [
                  Expanded(
                    flex: 118,
                    child: GestureDetector(onTap: () => Navigator.of(context).pushNamed('/image-viewer'), child: const ArtPanel('market')),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 82,
                    child: Column(
                      children: [
                        const Expanded(child: ArtPanel('green')),
                        const SizedBox(height: 6),
                        const Expanded(child: ArtPanel('cream')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                IconAction(_liked ? 'heart-filled' : 'heart-outline', '${26 + (_liked ? 1 : 0)}', active: _liked, activeColor: c.coral, onTap: () => setState(() => _liked = !_liked)),
                IconAction('message-outline', '${3 + (_comments.length - 2)}'),
                const Spacer(),
                IconAction(_saved ? 'bookmark-filled' : 'bookmark-outline', '${12 + (_saved ? 1 : 0)}', active: _saved, activeColor: c.primarySoftInk, onTap: () => setState(() => _saved = !_saved)),
              ],
            ),
            SectionTitle('评论', trailing: Text('${3 + (_comments.length - 2)} 条回应', style: uiSans(size: 13, color: c.muted, height: 1.5))),
            for (var i = 0; i < _comments.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              _comment(context, _comments[i], i == 0),
            ],
          ],
        ),
      ),
    );
  }

  Widget _comment(BuildContext context, _CommentData c0, bool hasReply) {
    final c = context.c;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Avatar(c0.avatar, tone: c0.tone, size: 32)),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(c0.name, style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5)),
                  const SizedBox(width: 8),
                  Text(c0.time, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                ],
              ),
              const SizedBox(height: 4),
              Text(c0.text, style: uiSans(size: 14, color: c.ink2, height: 1.7)),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => showUniToast(context, '回复功能会在完整版本里展开。'),
                child: SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Text('回复', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
                    ),
                  ),
                ),
              ),
              if (hasReply)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.fromLTRB(12, 11, 12, 2),
                  decoration: BoxDecoration(
                    color: c.surface2,
                    border: Border(left: BorderSide(color: c.sun, width: 2)),
                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Avatar('周', tone: 'coral', size: 28),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('周姨', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.5)),
                                Text('回复 林野 · 52 分钟前', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text('九点在大马弄口，慢慢走，欢迎！', style: uiSans(size: 13, color: c.ink2, height: 1.7)),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => showUniToast(context, '回复功能会在完整版本里展开。'),
                              child: SizedBox(
                                height: 44,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Center(
                                    child: Text('回复', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
