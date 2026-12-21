import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _sent = false;

  void _openFriend() {
    final ctrl = TextEditingController();
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(
            title: '和 陈野 打个招呼',
            subtitle: '写一句想认识的理由，不写也可以。',
            onClose: () => Navigator.of(context).pop(),
          ),
          const FieldLabel('验证语', hint: '· 选填，最多 100 字'),
          const SizedBox(height: 7),
          UniTextField(
            controller: ctrl,
            hint: '比如：今晚想一起慢跑，零基础，会努力跟上。',
            maxLines: 4,
            maxLength: 100,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('发送申请', onTap: () {
                  Navigator.of(context).pop();
                  setState(() => _sent = true);
                  showUniToast(context, '好友申请已发给陈野。');
                }),
              ),
            ],
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _openMore() {
    final c = context.c;
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(title: '更多操作', subtitle: '希望每一次交流都让你觉得舒服。', onClose: () => Navigator.of(context).pop()),
          UniListCard(
            children: [
              UniListRow(
                leading: SizedBox(width: 24, height: 28, child: AppIcon('flag-outline', size: 20, color: c.muted)),
                title: '举报',
                subtitle: '广告、骚扰或其他不合适的内容',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed('/report');
                },
              ),
              UniListRow(
                leading: SizedBox(width: 24, height: 28, child: AppIcon('shield-check-outline', size: 20, color: c.coralInk)),
                title: '拉黑',
                subtitle: '彼此不再出现在广场和推荐里',
                onTap: () {
                  Navigator.of(context).pop();
                  showUniToast(context, '拉黑前会再向你确认；完整版本里会在这里生效。');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          UniButton('先不操作', kind: UniButtonKind.secondary, block: true, onTap: () => Navigator.of(context).pop()),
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
            TopNav(
              title: '认识一下',
              onBack: () => Navigator.of(context).pushReplacementNamed('/plaza'),
            ),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: c.line),
                boxShadow: c.shadowMd,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cover(context),
                      Padding(
                        // 头像在文档流中占 38px（76px 高 - 38px 上移），再加 name-row margin-top:12px。
                        // 叠加名字区行盒的 9px 偏差后，上内边距取 59 与设计稿基线对齐。
                        padding: const EdgeInsets.fromLTRB(18, 59, 18, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '陈野',
                                        style: uiSerif(
                                          size: 28,
                                          weight: FontWeight.w800,
                                          color: c.ink,
                                          height: 1.3,
                                          letterSpacing: -0.56,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text('男 · 24 · 杭州 · 自由摄影师', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                                      const SizedBox(height: 6),
                                      Text('刚刚在线', style: uiSans(size: 12, weight: FontWeight.w600, color: c.sageInk, height: 1.5)),
                                      // 设计稿中「刚刚在线」是 inline-flex 行盒，比连续 Text 高 12px；补齐后状态卡起线一致。
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(50),
                                  onTap: _openMore,
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
                                    child: AppIcon('dots-outline', size: 22, color: c.ink),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                              decoration: BoxDecoration(color: c.sunSoft, borderRadius: BorderRadius.circular(16)),
                              // 这句在设计稿里是一行；静态字重略宽会多折一行，用 FittedBox 在必要时按比例微缩，
                              // 保持单行状态条与下方 10px 的节奏。
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '“今晚西湖边，5 公里慢跑，等等新手。”',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: uiSans(size: 16, weight: FontWeight.w500, color: c.ink, height: 1.65, letterSpacing: -0.3),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text('白天拍人，晚上跑步。喜欢把城市走慢一点，也乐意把相机递给别人。', style: uiSans(size: 14, color: c.ink2, height: 1.75, letterSpacing: -0.3)),
                            const SizedBox(height: 14),
                            const Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                UniTag('#夜跑', kind: UniTagKind.solidPrimary),
                                UniTag('#摄影'),
                                UniTag('#零基础友好', kind: UniTagKind.sun),
                                UniTag('#Citywalk'),
                              ],
                            ),
                            const SizedBox(height: 18),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final total = constraints.maxWidth;
                                final friendW = (total - 10) * 0.58;
                                return Row(
                                  children: [
                                    SizedBox(
                                      width: friendW,
                                      child: UniButton(
                                        _sent ? '申请中' : '加个好友',
                                        icon: _sent ? 'check-outline' : 'user-plus-outline',
                                        block: true,
                                        kind: _sent ? UniButtonKind.soft : UniButtonKind.primary,
                                        onTap: _sent ? null : _openFriend,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: total - friendW - 10,
                                      child: UniButton(
                                        '先私聊',
                                        icon: 'message-outline',
                                        kind: UniButtonKind.ghost,
                                        block: true,
                                        onTap: () => Navigator.of(context).pushNamed('/chat'),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text('通常晚上在线', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                                const SizedBox(width: 18),
                                Text('杭州 · 西湖区', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 98,
                    left: 18,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.surface,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: c.surface, spreadRadius: 4)],
                      ),
                      child: const Avatar('野', tone: 'sun', size: 76),
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle(
              'TA 的动态',
              trailing: Text('2 条', style: uiSans(size: 13, color: c.muted, height: 1.6)),
            ),
            _ProfilePostCard(
              meta: '2 小时前 · 公开',
              tag: '夜跑',
              tagKind: UniTagKind.sun,
              text: '今晚 19:00，断桥出发。配速 7 分左右，不丢下任何人，第一次跑也完全可以。',
              mediaKind: 'run',
              likes: 14,
              comments: 3,
              saves: 5,
              onComment: () => Navigator.of(context).pushNamed('/post-detail'),
            ),
            const SizedBox(height: 12),
            _ProfilePostCard(
              meta: '昨天 22:10 · 公开',
              tag: '摄影',
              text: '拍完最后一组照片，沿着湖走回去。晚风很轻，决定今晚临时加一场慢跑。',
              likes: 9,
              comments: 1,
              saves: 4,
              onComment: () => Navigator.of(context).pushNamed('/post-detail'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 136,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF547DF0)],
                    stops: [0, 0.56, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -20,
              bottom: -76,
              child: Transform.rotate(
                angle: -10 * math.pi / 180,
                child: Container(
                  width: 332,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 20),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18,
              right: 26,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: c.sun,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.16), spreadRadius: 16)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePostCard extends StatefulWidget {
  final String meta, tag, text;
  final UniTagKind tagKind;
  final String? mediaKind;
  final int likes, comments, saves;
  final VoidCallback? onComment;
  const _ProfilePostCard({
    required this.meta,
    required this.tag,
    required this.text,
    this.tagKind = UniTagKind.neutral,
    this.mediaKind,
    required this.likes,
    required this.comments,
    required this.saves,
    this.onComment,
  });
  @override
  State<_ProfilePostCard> createState() => _ProfilePostCardState();
}

class _ProfilePostCardState extends State<_ProfilePostCard> {
  bool _liked = false;
  bool _saved = false;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: c.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.meta, style: uiSans(size: 12, color: c.muted, height: 1.5))),
              UniTag(widget.tag, kind: widget.tagKind),
            ],
          ),
          const SizedBox(height: 9),
          Text(widget.text, style: uiSans(size: 14, color: c.ink, height: 1.72)),
          if (widget.mediaKind != null) ...[
            const SizedBox(height: 11),
            SizedBox(height: 150, width: double.infinity, child: ArtPanel(widget.mediaKind!)),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: Row(
              children: [
                IconAction(
                  _liked ? 'heart-filled' : 'heart-outline',
                  '${widget.likes + (_liked ? 1 : 0)}',
                  active: _liked,
                  activeColor: c.coral,
                  onTap: () => setState(() => _liked = !_liked),
                ),
                IconAction('message-outline', '${widget.comments}', onTap: widget.onComment),
                const Spacer(),
                IconAction(
                  _saved ? 'bookmark-filled' : 'bookmark-outline',
                  '${widget.saves + (_saved ? 1 : 0)}',
                  active: _saved,
                  activeColor: c.primarySoftInk,
                  onTap: () => setState(() => _saved = !_saved),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
