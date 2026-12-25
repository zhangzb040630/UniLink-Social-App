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
import '../features/team/models/team_models.dart';
import '../features/team/providers/team_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/image_cropper_modal.dart';

class GroupChatScreen extends ConsumerStatefulWidget {
  const GroupChatScreen({super.key});

  @override
  ConsumerState<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends ConsumerState<GroupChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final _rng = math.Random();

  int _conversationId = 0;
  int _teamId = 0;
  String _teamTitle = '队伍群聊';
  String? _teamCoverUrl;
  String? _announcement;
  int _memberCount = 0;
  bool _dissolved = false;

  final Map<int, UserCardModel> _membersById = {};
  final List<ChatMessageModel> _messages = [];

  bool _initialized = false;
  bool _loading = true;
  bool _loadingOlder = false;
  bool _hasMoreHistory = false;
  bool _uploadingImage = false;
  String? _error;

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
    if (raw is GroupChatArgs) {
      _conversationId = raw.conversationId;
      _teamId = raw.teamId;
      _teamTitle = raw.teamTitle;
      _dissolved = raw.teamDissolved;
    }
    _wsSub = ref.read(wsClientProvider).frames.listen(_onWsFrame);
    Future.microtask(_initGroupChat);
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    if (_conversationId > 0) {
      _inboxNotifier?.clearActiveConversation(_conversationId);
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _initGroupChat() async {
    if (_conversationId <= 0) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '缺少群聊参数，请从消息列表或队伍详情进入。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    ref.read(inboxProvider.notifier).setActiveConversation(_conversationId);

    try {
      final messagesFuture = ref
          .read(chatRepositoryProvider)
          .listMessages(_conversationId, limit: 30);
      final teamFuture = _teamId > 0
          ? ref
              .read(teamRepositoryProvider)
              .getDetail(_teamId)
              .then<TeamDetailModel?>((v) => v)
              .catchError((_) => null)
          : Future<TeamDetailModel?>.value(null);

      final history = await messagesFuture;
      final teamDetail = await teamFuture;
      if (!mounted) return;

      if (teamDetail != null) {
        _teamTitle = teamDetail.title;
        _teamCoverUrl = teamDetail.coverUrl;
        _announcement = teamDetail.announcement;
        _memberCount = teamDetail.memberCount;
        _dissolved = teamDetail.dissolved;
        _membersById.clear();
        _membersById[teamDetail.leader.id] = teamDetail.leader;
        for (final m in teamDetail.members) {
          _membersById[m.user.id] = m.user;
        }
      }

      setState(() {
        _messages
          ..clear()
          ..addAll(history);
        _hasMoreHistory = history.length >= 30;
        _loading = false;
      });

      if (history.isNotEmpty) {
        unawaited(
          ref.read(inboxProvider.notifier).markConversationRead(_conversationId, history.last.id),
        );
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
        _error = '群聊记录加载失败，请稍后重试。';
      });
    }
  }

  Future<void> _loadOlder() async {
    if (_conversationId <= 0 || _loadingOlder || !_hasMoreHistory || _messages.isEmpty) {
      return;
    }
    final firstServerId = _messages.firstWhere((m) => m.id > 0, orElse: () => _messages.first).id;
    if (firstServerId <= 0) return;
    setState(() => _loadingOlder = true);
    try {
      final older = await ref.read(chatRepositoryProvider).listMessages(
            _conversationId,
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
      if (map == null) return;
      final incoming = ChatMessageModel.fromJson(map);
      if (incoming.conversationId != _conversationId) return;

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
        unawaited(
          ref.read(inboxProvider.notifier).markConversationRead(_conversationId, incoming.id),
        );
      }
      _scrollToBottom();
      return;
    }

    if (frame.type == 'NOTIFY') {
      final map = frame.notificationMap;
      if (map != null &&
          map['type']?.toString().toUpperCase() == 'TEAM_DISSOLVED' &&
          (map['targetId'] as num?)?.toInt() == _teamId) {
        setState(() => _dissolved = true);
        showUniToast(context, '队伍已解散，群聊已切换为只读模式。');
      }
      return;
    }

    if (frame.type == 'ERROR') {
      final errMsg = frame.errorMessage ?? '消息发送失败';
      final errCode = frame.errorCode;
      final pendingIdx = _messages.indexWhere((m) => m.pending);
      if (pendingIdx != -1) {
        setState(() {
          _messages[pendingIdx] = _messages[pendingIdx].copyWith(
            pending: false,
            failed: true,
            failReason: errMsg,
          );
          if (errCode == 50005) {
            _dissolved = true;
          }
        });
      }
      showUniToast(context, errMsg);
    }
  }

  String _nextClientMsgId() {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final salt = _rng.nextInt(90000) + 10000;
    return 'g_${ts}_$salt';
  }

  bool get _canSendText =>
      !_dissolved && !_loading && _conversationId > 0 && _input.text.trim().isNotEmpty;

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty || _dissolved || _conversationId <= 0) return;
    if (text.length > 1000) {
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
    if (_dissolved || _uploadingImage || _conversationId <= 0) return;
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
    if (_dissolved) return;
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
            conversationId: _conversationId,
            senderId: _myUserId,
            type: type,
            content: content,
            clientMsgId: clientMsgId,
            createdAt: DateTime.now(),
            pending: true,
          ),
        );
      }
    });
    _scrollToBottom();

    final ws = ref.read(wsClientProvider);
    final sentViaWs = ws.sendChat(
      clientMsgId: clientMsgId,
      conversationId: _conversationId,
      msgType: type,
      content: content,
    );
    if (sentViaWs) return;

    try {
      final saved = await ref.read(chatRepositoryProvider).sendMessageHttp(
            _conversationId,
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
        if (e.code == 50005) {
          _dissolved = true;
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
      });
      showUniToast(context, '消息发送失败，请稍后重试。');
    }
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
    final subtitle = _dissolved
        ? '队伍已解散 · 记录只读'
        : (_memberCount > 0 ? '$_memberCount 位成员' : '队伍群聊');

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
                    onTap: _teamId > 0
                        ? () => Navigator.of(context).pushNamed(
                              '/team-detail',
                              arguments: TeamDetailArgs(_teamId),
                            )
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GroupHeaderBadge(
                          label: avatarInitial(_teamTitle),
                          coverUrl: _teamCoverUrl,
                          dissolved: _dissolved,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _teamTitle,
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
                if (_teamId > 0)
                  IconCircleButton(
                    'users-outline',
                    onTap: () => Navigator.of(context).pushNamed(
                      '/team-detail',
                      arguments: TeamDetailArgs(_teamId),
                    ),
                  )
                else
                  const SizedBox(width: 44, height: 44),
              ],
            ),
          ),
          if (_announcement != null && _announcement!.trim().isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: AppIcon('bell-outline', size: 16, color: c.primarySoftInk),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: uiSans(size: 12, color: c.ink2, height: 1.65),
                        children: [
                          TextSpan(
                            text: '队长公告：',
                            style: uiSans(
                              size: 12,
                              weight: FontWeight.w700,
                              color: c.ink,
                              height: 1.65,
                            ),
                          ),
                          TextSpan(text: _announcement!.trim()),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody(context)),
          if (_error == null) _buildBottomBar(context),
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
              UniButton('重试', kind: UniButtonKind.soft, small: true, onTap: _initGroupChat),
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
            _dissolved ? '队伍已解散，没有历史聊天记录。' : '还没有群聊消息，先和队友打个招呼吧。',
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
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Center(
                  child: Text(
                    formatShortDateTime(m.createdAt),
                    style: uiSans(size: 12, color: c.muted, height: 1.5),
                  ),
                ),
              ),
            _msgRow(context, m),
          ],
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final c = context.c;
    if (_dissolved) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: c.surface2,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon('lock-outline', size: 16, color: c.muted),
            const SizedBox(width: 8),
            Text(
              '队伍已解散，群聊仅支持查看历史消息',
              style: uiSans(size: 13, weight: FontWeight.w600, color: c.muted, height: 1.4),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 7),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: IconCircleButton(
              'photo-outline',
              size: 44,
              onTap: _uploadingImage ? null : _pickAndSendImage,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: UniTextField(
              controller: _input,
              hint: '和队友说点什么…',
              minLines: 1,
              maxLines: 5,
              maxLength: 1000,
              borderRadius: 16,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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

  Widget _msgRow(BuildContext context, ChatMessageModel m) {
    final c = context.c;
    final isMe = m.senderId == _myUserId;
    final sender = _membersById[m.senderId];
    final senderName = sender?.nickname ?? '队友 #${m.senderId}';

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
      contentWidget = Container(
        constraints: const BoxConstraints(maxWidth: 274),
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
          style: uiSans(
            size: 16,
            color: isMe ? c.primaryInk : c.ink,
            height: 1.6,
            letterSpacing: -0.2,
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
                  onTap: m.senderId > 0
                      ? () => Navigator.of(context).pushNamed(
                            '/profile',
                            arguments: ProfileArgs(m.senderId),
                          )
                      : null,
                  child: Avatar(
                    avatarInitial(senderName),
                    tone: avatarToneForId(m.senderId),
                    imageUrl: sender?.avatarUrl,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 3),
                        child: Text(
                          senderName,
                          style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.4),
                        ),
                      ),
                      contentWidget,
                    ],
                  ),
                ),
              ] else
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

class _GroupHeaderBadge extends StatelessWidget {
  final String label;
  final String? coverUrl;
  final bool dissolved;

  const _GroupHeaderBadge({
    required this.label,
    this.coverUrl,
    this.dissolved = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fallback = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dissolved ? c.surface3 : null,
        borderRadius: BorderRadius.circular(12),
        gradient: dissolved
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF223F9B), Color(0xFF4F78F0)],
              ),
      ),
      child: Text(
        label,
        style: uiSerif(
          size: 16,
          weight: FontWeight.w800,
          color: dissolved ? c.muted : const Color(0xFFFFF9ED),
          height: 1,
        ),
      ),
    );
    final resolved = AppConfig.resolveMediaUrl(coverUrl);
    if (resolved.isEmpty || dissolved) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        resolved,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
