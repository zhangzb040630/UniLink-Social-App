package com.unilink.search;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.team.entity.Team;
import com.unilink.team.mapper.TeamMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class SearchIT extends AbstractIntegrationTest {

    @Autowired
    private TeamMapper teamMapper;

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

    @Test
    void search_users_teams_tags_and_tag_users() throws Exception {
        String viewerToken = registerFresh();
        String targetToken = registerFresh();
        String blockedToken = registerFresh();
        List<Long> presetIds = getPresetTagIds(viewerToken);

        // 自定义标签 "夜跑搭子"
        MvcResult customTagRes = mockMvc.perform(post("/api/tags/custom")
                        .header("Authorization", "Bearer " + viewerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", "夜跑搭子"))))
                .andExpect(status().isOk())
                .andReturn();
        long customTagId = objectMapper.readTree(customTagRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + viewerToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", presetIds.subList(0, 3), "customTags", List.of(), "currentStatus", "搜索"))))
                .andExpect(status().isOk());
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", List.of(customTagId, presetIds.get(0), presetIds.get(1)),
                                "customTags", List.of(), "currentStatus", "找夜跑"))))
                .andExpect(status().isOk());
        mockMvc.perform(put("/api/users/me/profile")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("nickname", "林间慢跑者", "gender", "UNKNOWN"))))
                .andExpect(status().isOk());
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + blockedToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", List.of(customTagId, presetIds.get(0), presetIds.get(1)),
                                "customTags", List.of(), "currentStatus", "被拉黑"))))
                .andExpect(status().isOk());

        long targetId = getUserId(targetToken);
        long blockedId = getUserId(blockedToken);
        mockMvc.perform(post("/api/blocks/" + blockedId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk());

        // 空关键词 -> 400
        mockMvc.perform(get("/api/search/users?keyword=   ").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isBadRequest());

        // 按昵称搜用户
        mockMvc.perform(get("/api/search/users?keyword=慢跑者").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].user.id").value(targetId))
                .andExpect(jsonPath("$.data.list[0].relation").value("NONE"));

        // 按标签名搜用户（自动排除被拉黑者）
        mockMvc.perform(get("/api/search/users?keyword=夜跑搭子").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].user.id").value(targetId));

        // 搜标签（带 userCount）
        mockMvc.perform(get("/api/search/tags?keyword=夜跑").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].id").value(customTagId))
                .andExpect(jsonPath("$.data[0].userCount").value(2));

        // 标签下用户列表（排除拉黑）与不存在标签 404
        mockMvc.perform(get("/api/tags/" + customTagId + "/users").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].id").value(targetId));
        mockMvc.perform(get("/api/tags/999999/users").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40409));

        // 搜队伍（复用私密与过期隐藏规则）
        MvcResult pubTeam = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("title", "晨跑探索队", "visibility", "PUBLIC"))))
                .andExpect(status().isOk())
                .andReturn();
        long pubTeamId = objectMapper.readTree(pubTeam.getResponse().getContentAsString()).path("data").path("id").asLong();
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("title", "晨跑私密队", "visibility", "PRIVATE"))))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/search/teams?keyword=晨跑").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].id").value(pubTeamId));

        Team expPatch = new Team();
        expPatch.setId(pubTeamId);
        expPatch.setEventTime(LocalDateTime.now(ZoneOffset.UTC).minusDays(4));
        teamMapper.updateById(expPatch);
        mockMvc.perform(get("/api/search/teams?keyword=晨跑").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }
}
