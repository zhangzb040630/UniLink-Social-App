package com.unilink.ws;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.TestFlywayConfig;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.client.standard.StandardWebSocketClient;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
@Import(TestFlywayConfig.class)
class WebSocketIT {

    private static final AtomicLong SEQ = new AtomicLong(System.currentTimeMillis() % 100_000L);

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private StringRedisTemplate redis;

    @BeforeEach
    void flushRedis() {
        redis.getConnectionFactory().getConnection().serverCommands().flushDb();
    }

    private String wsUrl(String query) {
        return "ws://127.0.0.1:" + port + "/ws" + query;
    }

    private HttpHeaders bearer(String token) {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        headers.setBearerAuth(token);
        return headers;
    }

    private String registerUser() throws Exception {
        long n = SEQ.incrementAndGet();
        Map<String, String> body = Map.of(
                "username", "wsu" + n,
                "password", "Passw0rd1",
                "phone", "15" + String.format("%09d", n % 1_000_000_000L));
        ResponseEntity<String> res = restTemplate.postForEntity("/api/auth/register", body, String.class);
        assertEquals(200, res.getStatusCode().value());
        return objectMapper.readTree(res.getBody()).path("data").path("token").asText();
    }

    private long completeOnboarding(String token) throws Exception {
        ResponseEntity<String> tagsRes = restTemplate.exchange(
                "/api/tags", HttpMethod.GET, new HttpEntity<>(bearer(token)), String.class);
        JsonNode tags = objectMapper.readTree(tagsRes.getBody()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode t : tags) {
            if (t.path("isPreset").asBoolean()) {
                ids.add(t.path("id").asLong());
            }
            if (ids.size() == 3) {
                break;
            }
        }
        ResponseEntity<String> res = restTemplate.exchange(
                "/api/users/me/onboarding",
                HttpMethod.PUT,
                new HttpEntity<>(Map.of("tagIds", ids, "customTags", List.of(), "currentStatus", "WS测试"), bearer(token)),
                String.class);
        assertEquals(200, res.getStatusCode().value());
        return objectMapper.readTree(res.getBody()).path("data").path("id").asLong();
    }

    private JsonNode waitForType(BlockingQueue<String> queue, String expectedType) throws Exception {
        long deadline = System.currentTimeMillis() + 5000L;
        while (System.currentTimeMillis() < deadline) {
            String raw = queue.poll(500, TimeUnit.MILLISECONDS);
            if (raw != null) {
                JsonNode node = objectMapper.readTree(raw);
                if (expectedType.equals(node.path("type").asText())) {
                    return node;
                }
            }
        }
        return null;
    }

    @Test
    void handshake_rejects_missing_invalid_and_unboarded_tokens() throws Exception {
        StandardWebSocketClient client = new StandardWebSocketClient();
        String unboardedToken = registerUser();

        assertThrows(Exception.class, () -> client.execute(new TextWebSocketHandler(), wsUrl("")).get(5, TimeUnit.SECONDS));
        assertThrows(Exception.class, () -> client.execute(new TextWebSocketHandler(), wsUrl("?token=bad-token")).get(5, TimeUnit.SECONDS));
        assertThrows(Exception.class, () -> client.execute(new TextWebSocketHandler(), wsUrl("?token=" + unboardedToken)).get(5, TimeUnit.SECONDS));
    }

    @Test
    void ping_chat_send_ack_msg_online_status_and_notify_push() throws Exception {
        String tokenA = registerUser();
        String tokenB = registerUser();
        long idA = completeOnboarding(tokenA);
        long idB = completeOnboarding(tokenB);

        // 打开私聊会话 & A 发布一条公开动态
        ResponseEntity<String> convRes = restTemplate.exchange(
                "/api/chat/private/" + idB, HttpMethod.POST, new HttpEntity<>(bearer(tokenA)), String.class);
        long convId = objectMapper.readTree(convRes.getBody()).path("data").path("conversationId").asLong();

        ResponseEntity<String> postRes = restTemplate.exchange(
                "/api/posts", HttpMethod.POST,
                new HttpEntity<>(Map.of("content", "WS 通知测试帖", "visibility", "PUBLIC"), bearer(tokenA)),
                String.class);
        long postId = objectMapper.readTree(postRes.getBody()).path("data").path("id").asLong();

        BlockingQueue<String> queueA = new LinkedBlockingQueue<>();
        BlockingQueue<String> queueB = new LinkedBlockingQueue<>();
        StandardWebSocketClient client = new StandardWebSocketClient();

        WebSocketSession sessionA = client.execute(new TextWebSocketHandler() {
            @Override
            protected void handleTextMessage(WebSocketSession session, TextMessage message) {
                queueA.add(message.getPayload());
            }
        }, wsUrl("?token=" + tokenA)).get(5, TimeUnit.SECONDS);

        WebSocketSession sessionB = client.execute(new TextWebSocketHandler() {
            @Override
            protected void handleTextMessage(WebSocketSession session, TextMessage message) {
                queueB.add(message.getPayload());
            }
        }, wsUrl("?token=" + tokenB)).get(5, TimeUnit.SECONDS);

        try {
            // 在线状态接口应返回 true
            ResponseEntity<String> onlineRes = restTemplate.exchange(
                    "/api/users/online?ids=" + idA + "," + idB,
                    HttpMethod.GET, new HttpEntity<>(bearer(tokenA)), String.class);
            JsonNode onlineData = objectMapper.readTree(onlineRes.getBody()).path("data");
            assertTrue(onlineData.path(String.valueOf(idA)).asBoolean());
            assertTrue(onlineData.path(String.valueOf(idB)).asBoolean());

            // PING -> PONG
            sessionA.sendMessage(new TextMessage("{\"type\":\"PING\"}"));
            assertNotNull(waitForType(queueA, "PONG"));

            // A 通过 WS 发送消息 -> A 收到 CHAT_ACK，A 与 B 都收到 CHAT_MSG
            String sendFrame = objectMapper.writeValueAsString(Map.of(
                    "type", "CHAT_SEND",
                    "clientMsgId", "ws-1",
                    "conversationId", convId,
                    "msgType", "TEXT",
                    "content", "嗨，WS 实时消息"));
            sessionA.sendMessage(new TextMessage(sendFrame));

            JsonNode ack = waitForType(queueA, "CHAT_ACK");
            assertNotNull(ack);
            assertEquals("ws-1", ack.path("clientMsgId").asText());

            JsonNode msgA = waitForType(queueA, "CHAT_MSG");
            JsonNode msgB = waitForType(queueB, "CHAT_MSG");
            assertNotNull(msgA);
            assertNotNull(msgB);
            assertEquals("嗨，WS 实时消息", msgB.path("message").path("content").asText());

            // B 通过 REST 点赞 A 的动态 -> 在线的 A 实时收到 NOTIFY
            restTemplate.exchange(
                    "/api/posts/" + postId + "/like", HttpMethod.POST, new HttpEntity<>(bearer(tokenB)), String.class);
            JsonNode notify = waitForType(queueA, "NOTIFY");
            assertNotNull(notify);
            assertEquals("POST_LIKE", notify.path("notification").path("type").asText());
        } finally {
            sessionA.close();
            sessionB.close();
        }
    }
}
