package com.unilink.ws;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.chat.dto.MessageDto;
import com.unilink.chat.service.ConversationService;
import com.unilink.chat.service.MessageService;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Component
public class UniWebSocketHandler extends TextWebSocketHandler {

    private static final Logger log = LoggerFactory.getLogger(UniWebSocketHandler.class);

    private final WsSessionRegistry registry;
    private final WsPusher pusher;
    private final MessageService messageService;
    private final ConversationService conversationService;
    private final ObjectMapper objectMapper;

    public UniWebSocketHandler(WsSessionRegistry registry,
                               WsPusher pusher,
                               MessageService messageService,
                               ConversationService conversationService,
                               ObjectMapper objectMapper) {
        this.registry = registry;
        this.pusher = pusher;
        this.messageService = messageService;
        this.conversationService = conversationService;
        this.objectMapper = objectMapper;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        Long userId = getUserId(session);
        if (userId != null) {
            registry.register(userId, session);
        }
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) {
        Long userId = getUserId(session);
        if (userId == null) {
            sendError(session, ErrorCode.UNAUTHORIZED.getCode(), ErrorCode.UNAUTHORIZED.getMessage());
            return;
        }
        registry.touch(userId, session);
        try {
            JsonNode root = objectMapper.readTree(message.getPayload());
            String frameType = root.path("type").asText("");
            switch (frameType) {
                case "PING" -> sendJson(session, Map.of("type", "PONG"));
                case "CHAT_SEND" -> handleChatSend(session, userId, root);
                case "READ" -> handleRead(userId, root);
                default -> sendError(session, ErrorCode.BAD_REQUEST.getCode(), "不支持的消息指令");
            }
        } catch (BusinessException e) {
            sendError(session, e.getErrorCode().getCode(), e.getMessage());
        } catch (Exception e) {
            log.warn("处理 WS 消息异常 userId={}: {}", userId, e.getMessage());
            sendError(session, ErrorCode.BAD_REQUEST.getCode(), "消息格式不正确");
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        registry.unregister(session);
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) {
        registry.unregister(session);
    }

    private void handleChatSend(WebSocketSession session, Long userId, JsonNode root) {
        JsonNode payload = root.has("payload") && root.get("payload").isObject() ? root.get("payload") : root;
        String clientMsgId = textOrNull(payload, "clientMsgId");
        Long conversationId = longOrNull(payload, "conversationId");
        String msgType = payload.has("msgType")
                ? textOrNull(payload, "msgType")
                : (root.has("payload") && payload.has("type") ? textOrNull(payload, "type") : "TEXT");
        String content = textOrNull(payload, "content");

        if (conversationId == null) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "conversationId 不能为空");
        }
        MessageDto saved = messageService.send(userId, conversationId, clientMsgId, msgType, content);

        Map<String, Object> ack = new LinkedHashMap<>();
        ack.put("type", "CHAT_ACK");
        ack.put("clientMsgId", saved.clientMsgId());
        ack.put("messageId", saved.id());
        ack.put("createdAt", saved.createdAt());
        sendJson(session, ack);

        List<Long> memberIds = conversationService.memberIds(conversationId);
        pusher.pushChatMessage(memberIds, saved);
    }

    private void handleRead(Long userId, JsonNode root) {
        JsonNode payload = root.has("payload") && root.get("payload").isObject() ? root.get("payload") : root;
        Long conversationId = longOrNull(payload, "conversationId");
        Long lastReadMessageId = longOrNull(payload, "lastReadMessageId");
        if (conversationId == null || lastReadMessageId == null) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "已读上报参数不完整");
        }
        messageService.markRead(userId, conversationId, lastReadMessageId);
    }

    private void sendError(WebSocketSession session, int code, String message) {
        sendJson(session, Map.of(
                "type", "ERROR",
                "code", code,
                "message", message == null ? "请求失败" : message
        ));
    }

    private void sendJson(WebSocketSession session, Object body) {
        try {
            registry.sendRaw(session, new TextMessage(objectMapper.writeValueAsString(body)));
        } catch (Exception e) {
            log.warn("序列化 WS 响应失败: {}", e.getMessage());
        }
    }

    private static Long getUserId(WebSocketSession session) {
        Object val = session.getAttributes().get(AuthHandshakeInterceptor.ATTR_USER_ID);
        return val instanceof Long id ? id : null;
    }

    private static String textOrNull(JsonNode node, String field) {
        JsonNode child = node.get(field);
        return (child == null || child.isNull()) ? null : child.asText();
    }

    private static Long longOrNull(JsonNode node, String field) {
        JsonNode child = node.get(field);
        return (child == null || child.isNull() || !child.canConvertToLong()) ? null : child.asLong();
    }
}
