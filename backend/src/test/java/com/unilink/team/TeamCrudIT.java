package com.unilink.team;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.team.entity.Team;
import com.unilink.team.mapper.TeamMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class TeamCrudIT extends AbstractIntegrationTest {

    @Autowired
    private FriendshipMapper friendshipMapper;

    @Autowired
    private TeamMapper teamMapper;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private void makeFriends(long u1, long u2) {
        Friendship f = new Friendship();
        f.setUserAId(Math.min(u1, u2));
        f.setUserBId(Math.max(u1, u2));
        f.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        friendshipMapper.insert(f);
    }

    private Set<Long> fetchTeamIds(String token, String path) throws Exception {
        MvcResult res = mockMvc.perform(get(path).header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode list = objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("list");
        Set<Long> ids = new HashSet<>();
        for (JsonNode item : list) {
            ids.add(item.path("id").asLong());
        }
        return ids;
    }

    @Test
    void create_edit_announcement_search_visibility_and_expiration() throws Exception {
        String leaderToken = registerFresh();
        String friendToken = registerFresh();
        String strangerToken = registerFresh();
        completeOnboarding(leaderToken);
        completeOnboarding(friendToken);
        completeOnboarding(strangerToken);
        long leaderId = getUserId(leaderToken);
        long friendId = getUserId(friendToken);
        makeFriends(leaderId, friendId);

        // 参数校验失败：无标题、上限 1、密码太短、APPROVAL 无问题、敏感词
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("title", "   "))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("title", "夜跑", "maxMembers", 1))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", "密码局", "joinType", "PASSWORD", "password", "123"))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", "审核局", "joinType", "APPROVAL"))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("title", "刷单小分队"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40002));

        // 创建公开队伍（自动成为队长 + 群聊会话创建）
        MvcResult pubRes = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", "西湖夜跑 5km",
                                "description", "新手友好",
                                "coverUrl", "/uploads/team-cover/run.png",
                                "location", "断桥",
                                "visibility", "PUBLIC",
                                "joinType", "OPEN",
                                "maxMembers", 5))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.myRole").value("LEADER"))
                .andExpect(jsonPath("$.data.memberCount").value(1))
                .andExpect(jsonPath("$.data.conversationId").isNumber())
                .andReturn();
        long publicTeamId = objectMapper.readTree(pubRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        // 创建私密队伍
        MvcResult privRes = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", "私密桌游局",
                                "visibility", "PRIVATE",
                                "joinType", "OPEN"))))
                .andExpect(status().isOk())
                .andReturn();
        long privateTeamId = objectMapper.readTree(privRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        // 非队长不能编辑 / 改公告
        mockMvc.perform(put("/api/teams/" + publicTeamId + "/announcement")
                        .header("Authorization", "Bearer " + friendToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("announcement", "越权公告"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(41008));

        // 队长更新公告与编辑
        mockMvc.perform(put("/api/teams/" + publicTeamId + "/announcement")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("announcement", "今晚七点准时集合"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.announcement").value("今晚七点准时集合"));

        // 私密可见性：好友可见，陌生人列表不见且详情 403 PRIVATE_FORBIDDEN (41011)
        assertTrue(fetchTeamIds(friendToken, "/api/teams").contains(privateTeamId));
        assertFalse(fetchTeamIds(strangerToken, "/api/teams").contains(privateTeamId));
        mockMvc.perform(get("/api/teams/" + privateTeamId).header("Authorization", "Bearer " + friendToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/teams/" + privateTeamId).header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(41011));

        // 标题搜索
        assertTrue(fetchTeamIds(strangerToken, "/api/teams/search?keyword=夜跑").contains(publicTeamId));
        assertFalse(fetchTeamIds(strangerToken, "/api/teams/search?keyword=桌游").contains(privateTeamId));

        // 过期 1 天：ended=true，仍在公共列表展示
        Team patch1 = new Team();
        patch1.setId(publicTeamId);
        patch1.setEventTime(LocalDateTime.now(ZoneOffset.UTC).minusDays(1));
        teamMapper.updateById(patch1);
        mockMvc.perform(get("/api/teams/" + publicTeamId).header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.ended").value(true));
        assertTrue(fetchTeamIds(strangerToken, "/api/teams").contains(publicTeamId));

        // 过期 4 天：公共列表与搜索隐藏，但「我的队伍」仍保留
        Team patch4 = new Team();
        patch4.setId(publicTeamId);
        patch4.setEventTime(LocalDateTime.now(ZoneOffset.UTC).minusDays(4));
        teamMapper.updateById(patch4);
        assertFalse(fetchTeamIds(strangerToken, "/api/teams").contains(publicTeamId));
        assertFalse(fetchTeamIds(strangerToken, "/api/teams/search?keyword=夜跑").contains(publicTeamId));
        assertTrue(fetchTeamIds(leaderToken, "/api/teams/mine?role=created").contains(publicTeamId));
    }
}
