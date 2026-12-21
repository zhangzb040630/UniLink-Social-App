import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class PublishScreen extends StatefulWidget {
  const PublishScreen({super.key});
  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _text = TextEditingController(text: '今晚想沿西湖跑 5 公里，找几个零基础也不怕慢的搭子。');
  final _date = TextEditingController(text: '2026-12-20');
  final _time = TextEditingController(text: '22:00');
  final List<String> _photos = ['sunset'];
  int _visibility = 0;
  bool _expire = false;

  @override
  void dispose() {
    _text.dispose();
    _date.dispose();
    _time.dispose();
    super.dispose();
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
            TopNav(
              title: '说说此刻',
              leadingIcon: 'x-outline',
              onBack: () => Navigator.of(context).pushReplacementNamed('/plaza'),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('不用写得漂亮，清楚、真实就好。', style: uiSans(size: 13, color: c.ink2, height: 1.7)),
            ),
            UniCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                children: [
                  const Align(alignment: Alignment.centerLeft, child: FieldLabel('想说的话')),
                  SizedBox(
                    height: 128,
                    child: TextField(
                      controller: _text,
                      minLines: null,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      maxLength: 2000,
                      onChanged: (_) => setState(() {}),
                      style: uiSans(size: 16, color: c.ink, height: 1.78),
                      decoration: InputDecoration(
                        filled: false,
                        counterText: '',
                        border: InputBorder.none,
                        hintText: '此刻想说什么？比如：今晚想去西湖边跑 5 公里，有人一起吗？',
                        hintStyle: uiSans(size: 16, color: c.muted, height: 1.78),
                        contentPadding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4, top: 2),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text('${_text.text.length} / 2000', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const FieldLabel('照片', hint: '· 选填'),
                const Spacer(),
                Text('${_photos.length} / 9', style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
            const SizedBox(height: 9),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ArtPanel(_photos[i]),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => setState(() => _photos.removeAt(i)),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(color: Color(0x8F0E172B), shape: BoxShape.circle),
                                  child: const AppIcon('x-outline', size: 16, color: Color(0xFFFFF9ED)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_photos.length < 9)
                  GestureDetector(
                    onTap: () => setState(() => _photos.add(['sunset', 'lake', 'green', 'cream', 'photo', 'market'][_photos.length % 6])),
                    child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: c.lineStrong)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon('photo-plus-outline', size: 24, color: c.primary),
                          const SizedBox(height: 4),
                          Text('添加照片', style: uiSans(size: 13, weight: FontWeight.w500, color: c.muted, height: 1.5)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const FieldLabel('谁可以看'),
                const Spacer(),
                Text('随时可以改', style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill('公开', active: _visibility == 0, onTap: () => setState(() => _visibility = 0)),
                FilterPill('仅好友', active: _visibility == 1, onTap: () => setState(() => _visibility = 1)),
                FilterPill('部分好友', onTap: () => Navigator.of(context).pushNamed('/friend-picker')),
                FilterPill('私密', active: _visibility == 2, onTap: () => setState(() => _visibility = 2)),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('让这条动态过期', style: uiSans(size: 14, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                        const SizedBox(height: 2),
                        Text('到期后只对你自己可见，关系不必一直挂着。', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  GestureDetector(
                    onTap: () => setState(() => _expire = !_expire),
                    child: SizedBox(
                      width: 56,
                      height: 44,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 6,
                            left: 0,
                            right: 0,
                            height: 32,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                color: _expire ? c.primary : c.surface3,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 180),
                            top: 10,
                            left: _expire ? 28 : 4,
                            width: 24,
                            height: 24,
                            child: Container(
                              decoration: BoxDecoration(
                                color: c.surface,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 3, offset: const Offset(0, 1))],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_expire) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    flex: 115,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('过期日期', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
                        const SizedBox(height: 7),
                        UniTextField(controller: _date, hint: '2026-12-20'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 85,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('时间', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
                        const SizedBox(height: 7),
                        UniTextField(controller: _time, hint: '22:00'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  flex: 80,
                  child: SizedBox(
                    height: 50,
                    child: UniButton(
                      '存草稿',
                      kind: UniButtonKind.secondary,
                      block: true,
                      onTap: () => showUniToast(context, '草稿已记在心里，完整版本里会替你存好。'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 120,
                  child: SizedBox(
                    height: 50,
                    child: UniButton(
                      '发布动态',
                      block: true,
                      trailingIcon: 'arrow-right-outline',
                      onTap: () {
                        if (_text.text.trim().isEmpty) {
                          showUniToast(context, '写一句此刻想说的话吧。');
                          return;
                        }
                        showUniToast(context, '已发布，去广场看看吧。');
                        Navigator.of(context).pushReplacementNamed('/plaza');
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
