package com.unilink.friend;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.chat.entity.Conversation;
import com.unilink.chat.mapper.ConversationMapper;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class FriendFlowIT extends AbstractIntegrationTest {

    @Autowired
    private NotificationMapper notificationMapper;

    @Autowired
    private ConversationMapper conversationMapper;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private long sendRequest(String token, long toUserId, String message) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", toUserId, "message", message))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    @Test
    void friend_request_accept_reject_cancel_reapply_and_delete() throws Exception {
        String tokenA = registerFresh();
        String tokenB = registerFresh();
        completeOnboarding(tokenA);
        completeOnboarding(tokenB);
        long idA = getUserId(tokenA);
        long idB = getUserId(tokenB);

        // A -> B 申请
        long reqId = sendRequest(tokenA, idB, "你好，想认识你");
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, idB)
                .eq(Notification::getType, "FRIEND_REQUEST")));

        // 重复申请 -> 20002
        mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", idB))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(20002));

        // 反向申请 -> 20003
        mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + tokenB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", idA))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(20003));

        // A 撤回申请
        mockMvc.perform(post("/api/friends/requests/" + reqId + "/cancel")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());

        // 撤回后重新申请 -> B 拒绝 -> 收到 FRIEND_REJECTED
        long reqId2 = sendRequest(tokenA, idB, "再次打招呼");
        assertEquals(reqId, reqId2);
        mockMvc.perform(post("/api/friends/requests/" + reqId2 + "/reject")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, idA)
                .eq(Notification::getType, "FRIEND_REJECTED")));

        // 被拒后可再次发起 -> B 同意 -> 建立好友 + 私聊会话 + FRIEND_ACCEPTED 通知
        long reqId3 = sendRequest(tokenA, idB, "第三次");
        mockMvc.perform(post("/api/friends/requests/" + reqId3 + "/accept")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, idA)
                .eq(Notification::getType, "FRIEND_ACCEPTED")));

        mockMvc.perform(get("/api/friends").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(1))
                .andExpect(jsonPath("$.data[0].id").value(idB));

        Conversation conv = conversationMapper.selectOne(new LambdaQueryWrapper<Conversation>()
                .eq(Conversation::getType, "PRIVATE")
                .eq(Conversation::getUserAId, Math.min(idA, idB))
                .eq(Conversation::getUserBId, Math.max(idA, idB)));
        assertNotNull(conv);

        // 已是好友再申请 -> 20001
        mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", idB))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(20001));

        // 静默删除好友 -> 好友列表清空，可重新申请
        mockMvc.perform(delete("/api/friends/" + idB).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/friends").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(0));
        sendRequest(tokenA, idB, "重归于好");
    }

    @Test
    void block_removes_friendship_cancels_pending_and_blocks_new_requests() throws Exception {
        String tokenA = registerFresh();
        String tokenB = registerFresh();
        String tokenC = registerFresh();
        completeOnboarding(tokenA);
        completeOnboarding(tokenB);
        completeOnboarding(tokenC);
        long idA = getUserId(tokenA);
        long idB = getUserId(tokenB);
        long idC = getUserId(tokenC);

        // A 与 B 成为好友
        long reqAB = sendRequest(tokenA, idB, "hi");
        mockMvc.perform(post("/api/friends/requests/" + reqAB + "/accept")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk());

        // C 向 A 发 PENDING 申请
        long reqCA = sendRequest(tokenC, idA, "你好");

        // A 拉黑 B 和 C
        mockMvc.perform(post("/api/blocks/" + idB).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/blocks/" + idC).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());

        // A 与 B 的好友关系被解除
        mockMvc.perform(get("/api/friends").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(0));

        // C 发给 A 的申请被置为 CANCELLED
        mockMvc.perform(get("/api/friends/requests?type=sent").header("Authorization", "Bearer " + tokenC))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.list[0].id").value(reqCA))
                .andExpect(jsonPath("$.data.list[0].status").value("CANCELLED"));

        // 拉黑期间 B 不能向 A 发好友申请 -> 403 20004
        mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + tokenB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", idA))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(20004));

        // 黑名单列表与解除拉黑
        mockMvc.perform(get("/api/blocks").header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(2));

        mockMvc.perform(delete("/api/blocks/" + idB).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());
        // 解除后可重新申请
        sendRequest(tokenB, idA, "解除啦");
    }
}
