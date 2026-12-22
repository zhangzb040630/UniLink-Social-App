package com.unilink.ws;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;

import java.io.IOException;
import java.time.Duration;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

@Component
public class WsSessionRegistry {

    private static final Logger log = LoggerFactory.getLogger(WsSessionRegistry.class);
    private static final String ONLINE_KEY_PREFIX = "ws:online:";
    private static final Duration ONLINE_TTL = Duration.ofSeconds(90);
    private static final long IDLE_TIMEOUT_MS = 60_000L;

    private final Map<Long, Set<WebSocketSession>> userSessions = new ConcurrentHashMap<>();
    private final Map<String, Long> sessionLastActive = new ConcurrentHashMap<>();
    private final Map<String, Long> sessionUserMap = new ConcurrentHashMap<>();
    private final StringRedisTemplate redis;
    private final ObjectMapper objectMapper;

    public WsSessionRegistry(StringRedisTemplate redis, ObjectMapper objectMapper) {
        this.redis = redis;
        this.objectMapper = objectMapper;
    }

    public void register(Long userId, WebSocketSession session) {
        userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        sessionUserMap.put(session.getId(), userId);
        sessionLastActive.put(session.getId(), System.currentTimeMillis());
        try {
            String key = ONLINE_KEY_PREFIX + userId;
            redis.opsForSet().add(key, session.getId());
            redis.expire(key, ONLINE_TTL);
        } catch (Exception e) {
            log.warn("写入 Redis 在线状态失败 userId={}: {}", userId, e.getMessage());
        }
    }

    public void touch(Long userId, WebSocketSession session) {
        sessionLastActive.put(session.getId(), System.currentTimeMillis());
        if (userId != null) {
            try {
                redis.expire(ONLINE_KEY_PREFIX + userId, ONLINE_TTL);
            } catch (Exception e) {
                log.warn("续期 Redis 在线状态失败 userId={}: {}", userId, e.getMessage());
            }
        }
    }

    public void unregister(WebSocketSession session) {
        String sid = session.getId();
        sessionLastActive.remove(sid);
        Long userId = sessionUserMap.remove(sid);
        if (userId == null) {
            return;
        }
        Set<WebSocketSession> sessions = userSessions.get(userId);
        if (sessions != null) {
            sessions.remove(session);
            if (sessions.isEmpty()) {
                userSessions.remove(userId, sessions);
            }
        }
        try {
            String key = ONLINE_KEY_PREFIX + userId;
            redis.opsForSet().remove(key, sid);
            Long remaining = redis.opsForSet().size(key);
            if (remaining == null || remaining == 0L) {
                redis.delete(key);
            }
        } catch (Exception e) {
            log.warn("清理 Redis 在线状态失败 userId={}: {}", userId, e.getMessage());
        }
    }

    public void disconnectUser(Long userId) {
        if (userId == null) {
            return;
        }
        Set<WebSocketSession> sessions = userSessions.remove(userId);
        if (sessions != null) {
            for (WebSocketSession session : sessions) {
                try {
                    if (session.isOpen()) {
                        session.close(CloseStatus.POLICY_VIOLATION);
                    }
                } catch (IOException e) {
                    log.warn("断开被封禁用户 WS 连接失败 userId={}, sid={}: {}", userId, session.getId(), e.getMessage());
                } finally {
                    sessionLastActive.remove(session.getId());
                    sessionUserMap.remove(session.getId());
                }
            }
        }
        try {
            redis.delete(ONLINE_KEY_PREFIX + userId);
        } catch (Exception e) {
            log.warn("清理被封禁用户 Redis 在线状态失败 userId={}: {}", userId, e.getMessage());
        }
    }

    public boolean isOnline(Long userId) {
        if (userId == null) {
            return false;
        }
        return Boolean.TRUE.equals(redis.hasKey(ONLINE_KEY_PREFIX + userId));
    }

    public void sendToUser(Long userId, Object payload) {
        Set<WebSocketSession> sessions = userSessions.get(userId);
        if (sessions == null || sessions.isEmpty()) {
            return;
        }
        String json;
        try {
            json = objectMapper.writeValueAsString(payload);
        } catch (Exception e) {
            log.error("序列化 WS 消息失败 userId={}", userId, e);
            return;
        }
        TextMessage textMessage = new TextMessage(json);
        for (WebSocketSession session : sessions) {
            sendRaw(session, textMessage);
        }
    }

    public void sendRaw(WebSocketSession session, TextMessage message) {
        if (session == null || !session.isOpen()) {
            return;
        }
        synchronized (session) {
            if (!session.isOpen()) {
                return;
            }
            try {
                session.sendMessage(message);
            } catch (IOException e) {
                log.warn("发送 WS 消息失败 sid={}: {}", session.getId(), e.getMessage());
            }
        }
    }

    @Scheduled(fixedDelay = 30_000L)
    public void cleanupIdleSessions() {
        long cutoff = System.currentTimeMillis() - IDLE_TIMEOUT_MS;
        for (Map.Entry<Long, Set<WebSocketSession>> entry : userSessions.entrySet()) {
            for (WebSocketSession session : entry.getValue()) {
                Long lastActive = sessionLastActive.get(session.getId());
                if (lastActive == null || lastActive < cutoff) {
                    try {
                        session.close(CloseStatus.SESSION_NOT_RELIABLE);
                    } catch (IOException ignored) {
                    }
                    unregister(session);
                }
            }
        }
    }
}
