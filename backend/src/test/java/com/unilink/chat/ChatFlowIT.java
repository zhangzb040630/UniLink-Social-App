package com.unilink.chat;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class ChatFlowIT extends AbstractIntegrationTest {

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private long openPrivate(String token, long peerId) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/chat/private/" + peerId)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("conversationId").asLong();
    }

    @Test
    void stranger_quota_idempotency_friend_upgrade_unread_and_block() throws Exception {
        String tokenA = registerFresh();
        String tokenB = registerFresh();
        String tokenC = registerFresh();
        completeOnboarding(tokenA);
        completeOnboarding(tokenB);
        completeOnboarding(tokenC);
        long idA = getUserId(tokenA);
        long idB = getUserId(tokenB);

        long convId = openPrivate(tokenA, idB);

        // 非成员访问 -> 403 50004
        mockMvc.perform(get("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenC))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(50004));

        // 陌生人发图片 -> 403 50003
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "img-1", "type", "IMAGE", "content", "/uploads/chat/a.png"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(50003));

        // 陌生人超 30 字 -> 400 50002
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "long-1", "type", "TEXT", "content", "字".repeat(31)))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(50002));

        // 发 3 条 30 字内消息成功；重复 clientMsgId 幂等不扣第 2 次额度
        MvcResult m1 = mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "m-1", "type", "TEXT", "content", "你好呀 1"))))
                .andExpect(status().isOk())
                .andReturn();
        long m1Id = objectMapper.readTree(m1.getResponse().getContentAsString()).path("data").path("id").asLong();

        MvcResult m1Dup = mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "m-1", "type", "TEXT", "content", "你好呀 1"))))
                .andExpect(status().isOk())
                .andReturn();
        assertEquals(m1Id, objectMapper.readTree(m1Dup.getResponse().getContentAsString()).path("data").path("id").asLong());

        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "m-2", "type", "TEXT", "content", "你好呀 2"))))
                .andExpect(status().isOk());
        MvcResult m3 = mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "m-3", "type", "TEXT", "content", "字".repeat(30)))))
                .andExpect(status().isOk())
                .andReturn();
        long m3Id = objectMapper.readTree(m3.getResponse().getContentAsString()).path("data").path("id").asLong();

        // 第 4 条 -> 403 50001
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "m-4", "type", "TEXT", "content", "第四条"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(50001));

        // B 的会话列表：unread=3, isFriend=false, strangerRemaining=3
        mockMvc.perform(get("/api/chat/conversations").header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.list[0].id").value(convId))
                .andExpect(jsonPath("$.data.list[0].unread").value(3))
                .andExpect(jsonPath("$.data.list[0].isFriend").value(false))
                .andExpect(jsonPath("$.data.list[0].strangerRemaining").value(3));

        // B 上报已读到 m3 -> unread 归零；回退上报 m1 不增加未读
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/read")
                        .header("Authorization", "Bearer " + tokenB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("lastReadMessageId", m3Id))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/read")
                        .header("Authorization", "Bearer " + tokenB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("lastReadMessageId", m1Id))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/chat/conversations").header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.list[0].unread").value(0));

        // A/B 成为好友后可发图片与超过 30 字长文本
        MvcResult freq = mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", idB))))
                .andExpect(status().isOk())
                .andReturn();
        long reqId = objectMapper.readTree(freq.getResponse().getContentAsString()).path("data").path("id").asLong();
        mockMvc.perform(post("/api/friends/requests/" + reqId + "/accept")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "friend-img", "type", "IMAGE", "content", "/uploads/chat/ok.png"))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "friend-long", "type", "TEXT", "content", "长".repeat(120)))))
                .andExpect(status().isOk());

        // 拉黑后发送失败 -> 403 20004
        mockMvc.perform(post("/api/blocks/" + idA).header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "after-block", "type", "TEXT", "content", "还能发吗"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(20004));
    }

    @Test
    void team_chat_history_boundary_and_readonly_after_dissolve() throws Exception {
        String leaderToken = registerFresh();
        String lateJoinerToken = registerFresh();
        completeOnboarding(leaderToken);
        completeOnboarding(lateJoinerToken);

        MvcResult teamRes = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", "群聊测试队", "visibility", "PUBLIC", "joinType", "OPEN"))))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode teamData = objectMapper.readTree(teamRes.getResponse().getContentAsString()).path("data");
        long teamId = teamData.path("id").asLong();
        long convId = teamData.path("conversationId").asLong();

        // 队长发 1 条旧消息
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "team-old", "type", "TEXT", "content", "入队前消息"))))
                .andExpect(status().isOk());

        // 后加入者入队后看不到旧消息
        mockMvc.perform(post("/api/teams/" + teamId + "/join")
                        .header("Authorization", "Bearer " + lateJoinerToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + lateJoinerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(0));

        // 队长发新消息，后加入者可见
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "team-new", "type", "TEXT", "content", "欢迎新人"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + lateJoinerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(1))
                .andExpect(jsonPath("$.data[0].content").value("欢迎新人"));

        // 解散后群聊只读 -> 403 50005
        mockMvc.perform(post("/api/teams/" + teamId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + lateJoinerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "clientMsgId", "after-dissolve", "type", "TEXT", "content", "解散后"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(50005));
        // 历史消息仍可查看
        mockMvc.perform(get("/api/chat/conversations/" + convId + "/messages")
                        .header("Authorization", "Bearer " + lateJoinerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(1));
    }
}
