import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class _BubbleData {
  final bool me;
  final String text;
  const _BubbleData(this.me, this.text);
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_BubbleData> _messages = const [
    _BubbleData(false, '嗨，看到你也想夜跑。今晚西湖边一起吗？'),
    _BubbleData(true, '好呀，我零基础，会不会跟不上？'),
    _BubbleData(false, '不会，我压着最慢的配速。断桥 19:00 见？'),
  ].toList();
  int _remaining = 2;
  bool _requested = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty || _remaining <= 0) return;
    setState(() {
      _messages.add(_BubbleData(true, text));
      _input.clear();
      _remaining--;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  void _openFriend() {
    final ctrl = TextEditingController();
    showUniSheet(
      context,
      Column(
        children: [
          UniSheetHeader(title: '和 陈野 打个招呼', subtitle: '写一句想认识的理由，不写也可以。', onClose: () => Navigator.of(context).pop()),
          const FieldLabel('验证语', hint: '· 选填，最多 100 字'),
          const SizedBox(height: 7),
          UniTextField(controller: ctrl, hint: '比如：今晚想一起慢跑，零基础，会努力跟上。', maxLines: 4, maxLength: 100),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: UniButton('再想想', kind: UniButtonKind.secondary, onTap: () => Navigator.of(context).pop())),
              const SizedBox(width: 10),
              Expanded(
                child: UniButton('发送申请', onTap: () {
                  Navigator.of(context).pop();
                  setState(() => _requested = true);
                  showUniToast(context, '好友申请已发给陈野。');
                }),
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
    return UniScaffold(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                IconCircleButton('arrow-left-outline', onTap: () => Navigator.of(context).pushReplacementNamed('/messages')),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Avatar('野', tone: 'sun', size: 36),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('陈野', style: uiSans(size: 16, weight: FontWeight.w700, color: c.ink, height: 1.35)),
                          const SizedBox(height: 1),
                          Text('陌生人 · 刚刚在线', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.4)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 44, height: 44),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: _remaining > 0 ? c.sunSoft : c.coralSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _remaining > 0 ? c.sunLine : Colors.transparent),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _remaining > 0 ? c.sun : c.coral, borderRadius: BorderRadius.circular(11)),
                  child: AppIcon('shield-check-outline', size: 18, color: c.sunInk),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('还不是好友', style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.45)),
                      const SizedBox(height: 1),
                      Text(
                        _remaining > 0 ? '你还能发 $_remaining 条，每条不超过 30 字' : '先加为好友，再继续慢慢聊',
                        style: uiSans(size: 12, color: c.ink2, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                UniButton(
                  _requested ? '已申请' : '加为好友',
                  kind: _requested ? UniButtonKind.soft : UniButtonKind.sun,
                  small: true,
                  disabled: _requested,
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  onTap: _requested ? null : _openFriend,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 14),
                  child: Center(
                    child: Text('今天 19:38', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ),
                ),
                for (final m in _messages) _chatRow(context, m),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 9, 20, 7),
            decoration: BoxDecoration(
              color: c.bg,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: UniTextField(
                      controller: _input,
                      hint: '说句简单的开场白…',
                      maxLength: 30,
                      borderRadius: 24,
                      enabled: _remaining > 0,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _input.text.trim().isNotEmpty && _remaining > 0 ? _send : null,
                  child: Opacity(
                    opacity: _input.text.trim().isNotEmpty && _remaining > 0 ? 1 : 0.42,
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        boxShadow: c.buttonEdge,
                      ),
                      child: AppIcon('send-outline', size: 22, color: c.primaryInk),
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

  Widget _chatRow(BuildContext context, _BubbleData m) {
    final c = context.c;
    final bubble = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 282),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: m.me ? c.primary : c.surface,
          border: m.me ? null : Border.all(color: c.line),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(m.me ? 18 : 6),
            bottomRight: Radius.circular(m.me ? 6 : 18),
          ),
          boxShadow: c.shadowSm,
        ),
        child: Text(m.text, style: uiSans(size: 16, color: m.me ? c.primaryInk : c.ink, height: 1.6)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: m.me ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!m.me) ...[
            const Avatar('野', tone: 'sun', size: 32),
            const SizedBox(width: 8),
          ],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}
