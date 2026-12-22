package com.unilink.recommend;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class RecommendIT extends AbstractIntegrationTest {

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private List<Long> getPresetTagIds(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/tags").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode tags = objectMapper.readTree(res.getResponse().getContentAsString()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode t : tags) {
            if (t.path("isPreset").asBoolean()) {
                ids.add(t.path("id").asLong());
            }
        }
        return ids;
    }

    private void onboard(String token, List<Long> tagIds, String school, String city, String job, int age) throws Exception {
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", tagIds, "customTags", List.of(), "currentStatus", "推荐测试"))))
                .andExpect(status().isOk());
        mockMvc.perform(put("/api/users/me/profile")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "nickname", "user",
                                "gender", "UNKNOWN",
                                "birthday", LocalDate.now(ZoneOffset.UTC).minusYears(age).toString(),
                                "school", school,
                                "city", city,
                                "majorOrJob", job))))
                .andExpect(status().isOk());
    }

    private Set<Long> fetchRecIds(String token, boolean refresh) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/recommendations?refresh=" + refresh)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode list = objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("list");
        Set<Long> ids = new HashSet<>();
        for (JsonNode item : list) {
            ids.add(item.path("user").path("id").asLong());
        }
        return ids;
    }

    private long createCustomTag(String token, String name) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/tags/custom")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", name))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    @Test
    void recommends_by_score_excludes_relations_and_evicts_cache_on_friend_change() throws Exception {
        String viewerToken = registerFresh();
        String bestToken = registerFresh();
        String cityOnlyToken = registerFresh();
        String pendingToken = registerFresh();
        String blockedToken = registerFresh();

        // 使用独占自定义标签与独占城市，避免受其他集成测试存量用户干扰
        List<Long> viewerTags = List.of(
                createCustomTag(viewerToken, "推标甲"),
                createCustomTag(viewerToken, "推标乙"),
                createCustomTag(viewerToken, "推标丙"));
        List<Long> otherTags = List.of(
                createCustomTag(viewerToken, "推标丁"),
                createCustomTag(viewerToken, "推标戊"),
                createCustomTag(viewerToken, "推标己"));
        onboard(viewerToken, viewerTags, "推荐专属大学", "推荐测试城", "推荐工程师", 22);
        onboard(bestToken, viewerTags, "推荐专属大学", "推荐测试城", "推荐工程师", 22);
        onboard(cityOnlyToken, otherTags, "上海交大", "推荐测试城", "设计", 29);
        onboard(pendingToken, viewerTags, "推荐专属大学", "推荐测试城", "推荐工程师", 22);
        onboard(blockedToken, viewerTags, "推荐专属大学", "推荐测试城", "推荐工程师", 22);

        long bestId = getUserId(bestToken);
        long cityOnlyId = getUserId(cityOnlyToken);
        long pendingId = getUserId(pendingToken);
        long blockedId = getUserId(blockedToken);

        // pending 申请与拉黑
        mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + viewerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", pendingId))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/blocks/" + blockedId)
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk());

        MvcResult res = mockMvc.perform(get("/api/recommendations")
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.needMoreTags").value(false))
                .andExpect(jsonPath("$.data.list.length()").value(2))
                .andExpect(jsonPath("$.data.list[0].user.id").value(bestId))
                .andExpect(jsonPath("$.data.list[0].score").value(145))
                .andExpect(jsonPath("$.data.list[1].user.id").value(cityOnlyId))
                .andExpect(jsonPath("$.data.list[1].reason").value("你们都在 推荐测试城"))
                .andReturn();
        assertTrue(objectMapper.readTree(res.getResponse().getContentAsString(java.nio.charset.StandardCharsets.UTF_8))
                .path("data").path("list").get(0).path("reason").asText().startsWith("你们都喜欢 "));

        // 与 best 成为好友后，缓存应自动失效，best 不再出现在推荐中
        MvcResult freq = mockMvc.perform(post("/api/friends/requests")
                        .header("Authorization", "Bearer " + viewerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("toUserId", bestId))))
                .andExpect(status().isOk())
                .andReturn();
        long reqId = objectMapper.readTree(freq.getResponse().getContentAsString()).path("data").path("id").asLong();
        mockMvc.perform(post("/api/friends/requests/" + reqId + "/accept")
                        .header("Authorization", "Bearer " + bestToken))
                .andExpect(status().isOk());

        Set<Long> afterFriend = fetchRecIds(viewerToken, false);
        assertFalse(afterFriend.contains(bestId));
        assertTrue(afterFriend.contains(cityOnlyId));
        assertEquals(1, afterFriend.size());
    }
}
