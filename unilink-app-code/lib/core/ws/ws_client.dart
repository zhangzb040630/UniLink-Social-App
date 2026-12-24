import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';

enum WsConnectionState { disconnected, connecting, connected }

class WsFrame {
  final String type;
  final Map<String, dynamic> raw;

  const WsFrame({required this.type, required this.raw});

  factory WsFrame.fromJson(Map<String, dynamic> json) {
    return WsFrame(
      type: json['type']?.toString() ?? '',
      raw: json,
    );
  }

  String? get clientMsgId => raw['clientMsgId']?.toString();
  int? get messageId => (raw['messageId'] as num?)?.toInt();
  String? get createdAt => raw['createdAt']?.toString();
  int? get errorCode => (raw['code'] as num?)?.toInt();
  String? get errorMessage => raw['message']?.toString();

  Map<String, dynamic>? get messageMap =>
      raw['message'] is Map ? Map<String, dynamic>.from(raw['message'] as Map) : null;

  Map<String, dynamic>? get notificationMap =>
      raw['notification'] is Map ? Map<String, dynamic>.from(raw['notification'] as Map) : null;
}

typedef WsChannelConnector = WebSocketChannel Function(Uri uri);

class WsClient {
  static const Duration heartbeatInterval = Duration(seconds: 30);
  static const Duration maxReconnectDelay = Duration(seconds: 30);

  final WsChannelConnector _connector;
  final Duration _heartbeatInterval;
  final Duration _baseReconnectDelay;

  final _frameController = StreamController<WsFrame>.broadcast();
  final _stateController = StreamController<WsConnectionState>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  WsConnectionState _state = WsConnectionState.disconnected;
  String? _token;
  bool _manualDisconnect = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  WsClient({
    WsChannelConnector? connector,
    Duration? heartbeatInterval,
    Duration? baseReconnectDelay,
  })  : _connector = connector ?? WebSocketChannel.connect,
        _heartbeatInterval = heartbeatInterval ?? WsClient.heartbeatInterval,
        _baseReconnectDelay = baseReconnectDelay ?? const Duration(seconds: 1);

  Stream<WsFrame> get frames => _frameController.stream;
  Stream<WsConnectionState> get stateStream => _stateController.stream;
  WsConnectionState get state => _state;
  bool get isConnected => _state == WsConnectionState.connected;

  void connect(String token) {
    if (_disposed) return;
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) return;

    if (_token == cleanToken &&
        (_state == WsConnectionState.connected || _state == WsConnectionState.connecting)) {
      return;
    }

    _token = cleanToken;
    _manualDisconnect = false;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _openSocket();
  }

  void disconnect() {
    _manualDisconnect = true;
    _token = null;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _teardownSocket();
    _setState(WsConnectionState.disconnected);
  }

  bool sendChat({
    required String clientMsgId,
    required int conversationId,
    required String msgType,
    required String content,
  }) {
    return sendJson({
      'type': 'CHAT_SEND',
      'payload': {
        'clientMsgId': clientMsgId,
        'conversationId': conversationId,
        'type': msgType,
        'content': content,
      },
    });
  }

  bool sendRead({
    required int conversationId,
    required int lastReadMessageId,
  }) {
    return sendJson({
      'type': 'READ',
      'payload': {
        'conversationId': conversationId,
        'lastReadMessageId': lastReadMessageId,
      },
    });
  }

  bool sendPing() => sendJson({'type': 'PING'});

  bool sendJson(Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null || _state != WsConnectionState.connected) {
      return false;
    }
    try {
      ch.sink.add(jsonEncode(payload));
      return true;
    } catch (_) {
      _handleDisconnected();
      return false;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    disconnect();
    _frameController.close();
    _stateController.close();
  }

  void _openSocket() {
    if (_disposed || _manualDisconnect || _token == null) return;
    _teardownSocket();
    _setState(WsConnectionState.connecting);

    final url = AppConfig.wsUrl(_token!);
    WebSocketChannel channel;
    try {
      channel = _connector(Uri.parse(url));
    } catch (_) {
      _handleDisconnected();
      return;
    }

    _channel = channel;
    _sub = channel.stream.listen(
      _onMessage,
      onError: (_) => _handleDisconnected(),
      onDone: _handleDisconnected,
      cancelOnError: false,
    );

    // 监听 ready 以确认握手成功；若握手失败则自动走重连退避。
    channel.ready.then((_) {
      if (_disposed || _manualDisconnect || _channel != channel) return;
      _reconnectAttempt = 0;
      _setState(WsConnectionState.connected);
      _startHeartbeat();
    }).catchError((_) {
      if (_channel == channel) {
        _handleDisconnected();
      }
    });
  }

  void _onMessage(dynamic raw) {
    if (_disposed) return;
    if (_state != WsConnectionState.connected) {
      _reconnectAttempt = 0;
      _setState(WsConnectionState.connected);
      _startHeartbeat();
    }
    if (raw is! String || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final frame = WsFrame.fromJson(Map<String, dynamic>.from(decoded));
        if (!_frameController.isClosed) {
          _frameController.add(frame);
        }
      }
    } catch (_) {
      // 忽略无法解析的异常帧
    }
  }

  void _startHeartbeat() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_state == WsConnectionState.connected) {
        sendPing();
      }
    });
  }

  void _handleDisconnected() {
    _teardownSocket();
    _setState(WsConnectionState.disconnected);
    if (_disposed || _manualDisconnect || _token == null) return;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_reconnectTimer != null && _reconnectTimer!.isActive) return;
    final exp = math.min(_reconnectAttempt, 5);
    final delayMs = math.min(
      _baseReconnectDelay.inMilliseconds * (1 << exp),
      maxReconnectDelay.inMilliseconds,
    );
    _reconnectAttempt++;
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      _reconnectTimer = null;
      _openSocket();
    });
  }

  void _teardownSocket() {
    _pingTimer?.cancel();
    _pingTimer = null;
    final sub = _sub;
    _sub = null;
    sub?.cancel();
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        ch.sink.close();
      } catch (_) {
        // 忽略关闭异常
      }
    }
  }

  void _setState(WsConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }
}
