package com.unilink.notification;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class NotificationIT extends AbstractIntegrationTest {

    @Test
    void list_unread_mark_read_mark_all_and_forbid_other_user() throws Exception {
        String authorToken = registerFresh();
        String actorToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(actorToken);

        MvcResult postRes = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "通知测试动态"))))
                .andExpect(status().isOk())
                .andReturn();
        long postId = objectMapper.readTree(postRes.getResponse().getContentAsString()).path("data").path("id").asLong();

        // 点赞 + 收藏 -> 2 条未读通知
        mockMvc.perform(post("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + actorToken))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/posts/" + postId + "/favorite").header("Authorization", "Bearer " + actorToken))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/notifications/unread-count").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.count").value(2));

        MvcResult listRes = mockMvc.perform(get("/api/notifications").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(2))
                .andExpect(jsonPath("$.data.list[0].actor").isNotEmpty())
                .andReturn();
        JsonNode list = objectMapper.readTree(listRes.getResponse().getContentAsString()).path("data").path("list");
        long firstId = list.get(0).path("id").asLong();

        // 他人越权标记已读 -> 404 40408
        mockMvc.perform(post("/api/notifications/" + firstId + "/read")
                        .header("Authorization", "Bearer " + actorToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40408));

        // 单条已读 -> 未读 2 -> 1
        mockMvc.perform(post("/api/notifications/" + firstId + "/read")
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/notifications/unread-count").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.count").value(1));

        // 全部已读 -> 未读 0
        mockMvc.perform(post("/api/notifications/read-all")
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/notifications/unread-count").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.count").value(0));
    }
}
