import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../core/ws/ws_client.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/chat/models/chat_models.dart';
import '../features/chat/providers/realtime_providers.dart';
import '../features/friend/providers/friend_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/image_cropper_modal.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final _rng = math.Random();

  ChatArgs? _args;
  int? _conversationId;
  String _peerName = '';
  String? _peerAvatarUrl;
  bool _peerOnline = false;
  bool _isFriend = false;
  int _remaining = 3;
  bool _requested = false;

  bool _initialized = false;
  bool _loading = true;
  bool _loadingOlder = false;
  bool _hasMoreHistory = false;
  bool _uploadingImage = false;
  String? _error;

  final List<ChatMessageModel> _messages = [];
  StreamSubscription<WsFrame>? _wsSub;
  InboxController? _inboxNotifier;
  int _tempIdSeq = -1;

  int get _myUserId => ref.read(sessionProvider).user?.id ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _inboxNotifier = ref.read(inboxProvider.notifier);
    final raw = ModalRoute.of(context)?.settings.arguments;
    if (raw is ChatArgs) {
      _args = raw;
      _conversationId = raw.conversationId;
      _peerName = raw.peerName;
      _peerAvatarUrl = raw.peerAvatarUrl;
      _isFriend = raw.isFriend;
      _remaining = raw.strangerRemaining ?? 3;
    }
    _wsSub = ref.read(wsClientProvider).frames.listen(_onWsFrame);
    Future.microtask(_initChat);
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    if (_conversationId != null) {
      _inboxNotifier?.clearActiveConversation(_conversationId!);
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    final args = _args;
    if (args == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '缺少会话参数，请从消息列表或用户主页进入。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final chatRepo = ref.read(chatRepositoryProvider);
      var convId = _conversationId;
      if (convId == null || convId <= 0) {
        convId = await chatRepo.openPrivate(args.peerUserId);
      }
      if (!mounted) return;
      _conversationId = convId;
      ref.read(inboxProvider.notifier).setActiveConversation(convId);

      // 并行拉取消息历史与会话/关系元数据
      final messagesFuture = chatRepo.listMessages(convId, limit: 30);
      final convRefreshFuture =
          ref.read(inboxProvider.notifier).refreshConversations(silent: true);
      final homeFuture = ref
          .read(userRepositoryProvider)
          .getUserHome(args.peerUserId, page: 1)
          .then<UserHomeModel?>((v) => v)
          .catchError((_) => null);

      final history = await messagesFuture;
      await convRefreshFuture;
      final home = await homeFuture;
      if (!mounted) return;

      final convMeta = ref.read(inboxProvider).conversationById(convId);
      var isFriend = convMeta?.isFriend ?? _isFriend;
      var remaining = convMeta?.strangerRemaining ?? _remaining;
      var peerName = convMeta?.peerUser?.nickname ?? _peerName;
      var peerAvatarUrl = convMeta?.peerUser?.avatarUrl ?? _peerAvatarUrl;
      var peerOnline = convMeta?.peerUser?.online ?? _peerOnline;
      var requested = _requested;

      if (home != null) {
        peerName = home.profile.nickname;
        peerAvatarUrl = home.profile.avatarUrl;
        peerOnline = home.profile.online;
        if (home.relation == 'FRIEND') {
          isFriend = true;
        } else if (home.relation == 'PENDING_SENT' || home.relation == 'PENDING_OUT') {
          requested = true;
        }
      }

      setState(() {
        _messages
          ..clear()
          ..addAll(history);
        _hasMoreHistory = history.length >= 30;
        _isFriend = isFriend;
        _remaining = remaining;
        _peerName = peerName;
        _peerAvatarUrl = peerAvatarUrl;
        _peerOnline = peerOnline;
        _requested = requested;
        _loading = false;
      });

      if (history.isNotEmpty) {
        unawaited(ref.read(inboxProvider.notifier).markConversationRead(convId, history.last.id));
      }
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '聊天记录加载失败，请稍后重试。';
      });
    }
  }

  Future<void> _loadOlder() async {
    final convId = _conversationId;
    if (convId == null || _loadingOlder || !_hasMoreHistory || _messages.isEmpty) {
      return;
    }
    final firstServerId = _messages.firstWhere((m) => m.id > 0, orElse: () => _messages.first).id;
    if (firstServerId <= 0) return;
    setState(() => _loadingOlder = true);
    try {
      final older = await ref.read(chatRepositoryProvider).listMessages(
            convId,
            beforeId: firstServerId,
            limit: 30,
          );
      if (!mounted) return;
      final existingIds = _messages.map((m) => m.id).toSet();
      final filtered = older.where((m) => !existingIds.contains(m.id)).toList();
      setState(() {
        _messages.insertAll(0, filtered);
        _hasMoreHistory = older.length >= 30;
        _loadingOlder = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loadingOlder = false);
        showUniToast(context, '加载更早消息失败。');
      }
    }
  }

  void _onWsFrame(WsFrame frame) {
    if (!mounted) return;
    final convId = _conversationId;

    if (frame.type == 'CHAT_ACK') {
      final clientMsgId = frame.clientMsgId;
      final msgId = frame.messageId;
      if (clientMsgId == null || msgId == null) return;
      final idx = _messages.indexWhere((m) => m.clientMsgId == clientMsgId);
      if (idx != -1) {
        setState(() {
          _messages[idx] = _messages[idx].copyWith(
            id: msgId,
            createdAt: parseUtcDateTime(frame.createdAt) ?? _messages[idx].createdAt,
            pending: false,
            failed: false,
            clearFailReason: true,
          );
        });
      }
      return;
    }

    if (frame.type == 'CHAT_MSG') {
      final map = frame.messageMap;
      if (map == null || convId == null) return;
      final incoming = ChatMessageModel.fromJson(map);
      if (incoming.conversationId != convId) return;

      final byId = _messages.indexWhere((m) => m.id > 0 && m.id == incoming.id);
      if (byId != -1) return;

      final byClientId = incoming.clientMsgId == null
          ? -1
          : _messages.indexWhere((m) => m.clientMsgId == incoming.clientMsgId);

      setState(() {
        if (byClientId != -1) {
          _messages[byClientId] = incoming;
        } else {
          _messages.add(incoming);
        }
      });
      if (incoming.id > 0) {
        unawaited(ref.read(inboxProvider.notifier).markConversationRead(convId, incoming.id));
      }
      _scrollToBottom();
      return;
    }

    if (frame.type == 'NOTIFY') {
      final map = frame.notificationMap;
      if (map != null &&
          map['type']?.toString().toUpperCase() == 'FRIEND_ACCEPTED' &&
          (map['actor'] is Map &&
              ((map['actor'] as Map)['id'] as num?)?.toInt() == _args?.peerUserId)) {
        setState(() => _isFriend = true);
      }
      return;
    }

    if (frame.type == 'ERROR') {
      final errMsg = frame.errorMessage ?? '消息发送失败';
      final errCode = frame.errorCode;
      final pendingIdx = _messages.indexWhere((m) => m.pending);
      if (pendingIdx != -1) {
        setState(() {
          final failedMsg = _messages[pendingIdx];
          _messages[pendingIdx] = failedMsg.copyWith(
            pending: false,
            failed: true,
            failReason: errMsg,
          );
          if (!_isFriend && errCode != 50001) {
            _remaining = (_remaining + 1).clamp(0, 3);
          }
          if (errCode == 50001) {
            _remaining = 0;
          } else if (errCode == 50003) {
            _isFriend = false;
          }
        });
      }
      showUniToast(context, errMsg);
    }
  }

  String _nextClientMsgId() {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final salt = _rng.nextInt(90000) + 10000;
    return 'p_${ts}_$salt';
  }

  bool get _canSendText {
    if (_conversationId == null || _loading) return false;
    if (_input.text.trim().isEmpty) return false;
    if (!_isFriend && _remaining <= 0) return false;
    return true;
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty || _conversationId == null) return;
    if (!_isFriend) {
      if (_remaining <= 0) {
        showUniToast(context, '非好友最多发送 3 条消息，请先添加好友。');
        return;
      }
      if (text.length > 30) {
        showUniToast(context, '非好友单条消息不能超过 30 字。');
        return;
      }
    } else if (text.length > 1000) {
      showUniToast(context, '单条消息不能超过 1000 字。');
      return;
    }

    _input.clear();
    await _dispatchMessage(
      clientMsgId: _nextClientMsgId(),
      type: 'TEXT',
      content: text,
      isRetry: false,
    );
  }

  Future<void> _pickAndSendImage() async {
    if (!_isFriend) {
      showUniToast(context, '成为好友后才能发送图片。');
      return;
    }
    if (_uploadingImage || _conversationId == null) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 1920,
    );
    if (picked == null || !mounted) return;

    final rawBytes = await picked.readAsBytes();
    final err = validatePickedImageBytes(rawBytes);
    if (err != null) {
      if (mounted) showUniToast(context, err);
      return;
    }
    if (!mounted) return;
    final cropped = await showImageCropperModal(
      context,
      imageBytes: rawBytes,
      filename: picked.name.isNotEmpty ? picked.name : 'chat.jpg',
      cropShape: CropShape.rect,
      aspectOptions: kContentCropAspectOptions,
      title: '裁剪图片',
      maxOutputDimension: 1200,
    );
    if (cropped == null || !mounted) return;
    if (cropped.bytes.length > kMaxUploadImageBytes) {
      showUniToast(context, '图片大小超过 10 MB，请换一张再试。');
      return;
    }

    setState(() => _uploadingImage = true);
    try {
      final url = await ref.read(userRepositoryProvider).uploadImage(
            scene: 'chat',
            bytes: cropped.bytes,
            filename: cropped.filename,
          );
      if (!mounted) return;
      if (url.isEmpty) {
        showUniToast(context, '图片上传失败，请重试。');
        return;
      }
      await _dispatchMessage(
        clientMsgId: _nextClientMsgId(),
        type: 'IMAGE',
        content: url,
        isRetry: false,
      );
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '图片上传失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _retryMessage(ChatMessageModel msg) async {
    final clientMsgId = msg.clientMsgId ?? _nextClientMsgId();
    await _dispatchMessage(
      clientMsgId: clientMsgId,
      type: msg.type,
      content: msg.content,
      isRetry: true,
    );
  }

  Future<void> _dispatchMessage({
    required String clientMsgId,
    required String type,
    required String content,
    required bool isRetry,
  }) async {
    final convId = _conversationId;
    if (convId == null) return;

    setState(() {
      if (isRetry) {
        final idx = _messages.indexWhere((m) => m.clientMsgId == clientMsgId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            pending: true,
            failed: false,
            clearFailReason: true,
          );
        }
      } else {
        _messages.add(
          ChatMessageModel(
            id: _tempIdSeq--,
            conversationId: convId,
            senderId: _myUserId,
            type: type,
            content: content,
            clientMsgId: clientMsgId,
            createdAt: DateTime.now(),
            pending: true,
          ),
        );
      }
      if (!_isFriend) {
        _remaining = (_remaining - 1).clamp(0, 3);
      }
    });
    _scrollToBottom();

    final ws = ref.read(wsClientProvider);
    final sentViaWs = ws.sendChat(
      clientMsgId: clientMsgId,
      conversationId: convId,
      msgType: type,
      content: content,
    );
    if (sentViaWs) return;

    // WS 暂未连接时降级走 HTTP 发送接口，使用同一 clientMsgId 保证幂等
    try {
      final saved = await ref.read(chatRepositoryProvider).sendMessageHttp(
            convId,
            clientMsgId: clientMsgId,
            type: type,
            content: content,
          );
      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.clientMsgId == clientMsgId);
        if (idx != -1) {
          _messages[idx] = saved;
        }
      });
      ref.read(inboxProvider.notifier).applyMessageUpdate(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.clientMsgId == clientMsgId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            pending: false,
            failed: true,
            failReason: e.message,
          );
        }
        if (!_isFriend && e.code != 50001) {
          _remaining = (_remaining + 1).clamp(0, 3);
        }
        if (e.code == 50001) {
          _remaining = 0;
        } else if (e.code == 50003) {
          _isFriend = false;
        }
      });
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.clientMsgId == clientMsgId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            pending: false,
            failed: true,
            failReason: '网络异常，请重试',
          );
        }
        if (!_isFriend) {
          _remaining = (_remaining + 1).clamp(0, 3);
        }
      });
      showUniToast(context, '消息发送失败，请稍后重试。');
    }
  }

  void _openFriendSheet() {
    final peerId = _args?.peerUserId;
    if (peerId == null) return;
    showFriendRequestSheet(
      context,
      _peerName,
      hint: '比如：今晚想一起慢跑，零基础，会努力跟上。',
      onSubmit: (message) async {
        try {
          await ref.read(friendRepositoryProvider).sendRequest(
                peerId,
                message: message.isEmpty ? null : message,
              );
          if (!mounted) return true;
          setState(() => _requested = true);
          showUniToast(context, '好友申请已发给$_peerName。');
          return true;
        } on ApiException catch (e) {
          if (mounted) {
            if (e.code == 20001) {
              setState(() => _isFriend = true);
            } else if (e.code == 20002) {
              setState(() => _requested = true);
            }
            showUniToast(context, e.message);
          }
          return false;
        } catch (_) {
          if (mounted) showUniToast(context, '发送失败，请稍后重试。');
          return false;
        }
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _shouldShowTimeDivider(int index) {
    final current = _messages[index].createdAt;
    if (current == null) return false;
    if (index == 0) return true;
    final prev = _messages[index - 1].createdAt;
    if (prev == null) return true;
    return current.difference(prev).inMinutes.abs() >= 5;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final peerId = _args?.peerUserId ?? 0;
    final subtitle = _isFriend
        ? (_peerOnline ? '好友 · 在线' : '好友')
        : (_peerOnline ? '陌生人 · 在线' : '陌生人');

    return UniScaffold(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                IconCircleButton(
                  'arrow-left-outline',
                  onTap: () {
                    final nav = Navigator.of(context);
                    if (nav.canPop()) {
                      nav.pop();
                    } else {
                      nav.pushReplacementNamed('/messages');
                    }
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: peerId > 0
                        ? () => Navigator.of(context).pushNamed(
                              '/profile',
                              arguments: ProfileArgs(peerId),
                            )
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Avatar(
                          avatarInitial(_peerName),
                          tone: avatarToneForId(peerId),
                          imageUrl: _peerAvatarUrl,
                          size: 36,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _peerName.isEmpty ? '私聊' : _peerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: uiSans(
                                  size: 16,
                                  weight: FontWeight.w700,
                                  color: c.ink,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: uiSans(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: c.muted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(width: 44, height: 44),
              ],
            ),
          ),
          if (!_loading && _error == null && !_isFriend)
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
                    decoration: BoxDecoration(
                      color: _remaining > 0 ? c.sun : c.coral,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: AppIcon('shield-check-outline', size: 18, color: c.sunInk),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '还不是好友',
                          style: uiSans(size: 13, weight: FontWeight.w700, color: c.ink, height: 1.45),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          _remaining > 0
                              ? '你还能发 $_remaining 条，每条不超过 30 字（禁发图片）'
                              : '已达 3 条上限，先加为好友再继续聊',
                          style: uiSans(size: 12, color: c.ink2, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_requested)
                    FriendStatusIconButton(
                      status: FriendActionStatus.pending,
                      size: 38,
                      background: c.surface,
                      borderColor: c.sunLine,
                    )
                  else
                    UniButton(
                      '加为好友',
                      kind: UniButtonKind.sun,
                      small: true,
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      onTap: _openFriendSheet,
                    ),
                ],
              ),
            ),
          Expanded(child: _buildBody(context)),
          if (_error == null) _buildInputBar(context),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final c = context.c;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: uiSans(size: 14, color: c.muted, height: 1.6)),
              const SizedBox(height: 16),
              UniButton('重试', kind: UniButtonKind.soft, small: true, onTap: _initChat),
            ],
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            _isFriend ? '打个招呼，开启今天的对话吧。' : '发一句轻松的开场白吧，陌生人最多可发 3 条。',
            textAlign: TextAlign.center,
            style: uiSans(size: 13, color: c.muted, height: 1.65),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      itemCount: _messages.length + (_hasMoreHistory ? 1 : 0),
      itemBuilder: (context, rawIdx) {
        if (_hasMoreHistory && rawIdx == 0) {
          return Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Center(
              child: GestureDetector(
                onTap: _loadingOlder ? null : _loadOlder,
                child: Text(
                  _loadingOlder ? '正在加载更早消息…' : '查看更早消息',
                  style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.5),
                ),
              ),
            ),
          );
        }
        final idx = _hasMoreHistory ? rawIdx - 1 : rawIdx;
        final m = _messages[idx];
        return Column(
          children: [
            if (_shouldShowTimeDivider(idx))
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Center(
                  child: Text(
                    formatShortDateTime(m.createdAt),
                    style: uiSans(size: 12, color: c.muted, height: 1.5),
                  ),
                ),
              ),
            _chatRow(context, m),
          ],
        );
      },
    );
  }

  Widget _buildInputBar(BuildContext context) {
    final c = context.c;
    final enabled = !_loading && (_isFriend || _remaining > 0);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 7),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isFriend) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: IconCircleButton(
                'photo-outline',
                size: 44,
                onTap: _uploadingImage ? null : _pickAndSendImage,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: UniTextField(
              controller: _input,
              hint: _isFriend
                  ? '说点什么…'
                  : (_remaining > 0 ? '说句简单的开场白（≤30字）…' : '请先加为好友后再发消息'),
              minLines: 1,
              maxLines: 5,
              maxLength: _isFriend ? 1000 : 30,
              borderRadius: 16,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabled: enabled,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _canSendText ? _sendText : null,
            child: Opacity(
              opacity: _canSendText ? 1 : 0.42,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primary,
                  shape: BoxShape.circle,
                  boxShadow: _canSendText ? c.buttonEdge : null,
                ),
                child: AppIcon('send-outline', size: 22, color: c.primaryInk),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chatRow(BuildContext context, ChatMessageModel m) {
    final c = context.c;
    final isMe = m.senderId == _myUserId;
    final peerId = _args?.peerUserId ?? 0;

    Widget contentWidget;
    if (m.isImage) {
      final resolved = AppConfig.resolveMediaUrl(m.content);
      contentWidget = GestureDetector(
        onTap: () => Navigator.of(context).pushNamed(
          '/image-viewer',
          arguments: ImageViewerArgs(imageUrls: [resolved]),
        ),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMe ? 18 : 6),
              bottomRight: Radius.circular(isMe ? 6 : 18),
            ),
            border: Border.all(color: c.line),
            boxShadow: c.shadowSm,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              resolved,
              width: 188,
              height: 136,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 188,
                height: 136,
                color: c.surface2,
                alignment: Alignment.center,
                child: Text('图片加载失败', style: uiSans(size: 12, color: c.muted)),
              ),
            ),
          ),
        ),
      );
    } else {
      contentWidget = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 274),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: isMe ? c.primary : c.surface,
            border: isMe ? null : Border.all(color: c.line),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMe ? 18 : 6),
              bottomRight: Radius.circular(isMe ? 6 : 18),
            ),
            boxShadow: c.shadowSm,
          ),
          child: Text(
            m.content,
            style: uiSans(size: 16, color: isMe ? c.primaryInk : c.ink, height: 1.6),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isMe) ...[
                GestureDetector(
                  onTap: peerId > 0
                      ? () => Navigator.of(context).pushNamed(
                            '/profile',
                            arguments: ProfileArgs(peerId),
                          )
                      : null,
                  child: Avatar(
                    avatarInitial(_peerName),
                    tone: avatarToneForId(peerId),
                    imageUrl: _peerAvatarUrl,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Opacity(
                  opacity: m.pending ? 0.72 : 1,
                  child: contentWidget,
                ),
              ),
            ],
          ),
          if (m.failed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: GestureDetector(
                onTap: () => _retryMessage(m),
                child: Text(
                  '${m.failReason ?? '发送失败'} · 点此重发',
                  style: uiSans(size: 12, weight: FontWeight.w600, color: c.danger, height: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
