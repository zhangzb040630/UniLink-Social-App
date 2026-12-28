package com.unilink.team;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.chat.service.ConversationService;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import com.unilink.team.entity.Team;
import com.unilink.team.entity.TeamJoinRequest;
import com.unilink.team.mapper.TeamJoinRequestMapper;
import com.unilink.team.mapper.TeamMapper;
import com.unilink.team.mapper.TeamMemberMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.atomic.AtomicInteger;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class TeamJoinFlowIT extends AbstractIntegrationTest {

    @Autowired
    private NotificationMapper notificationMapper;

    @Autowired
    private ConversationService conversationService;

    @Autowired
    private TeamMapper teamMapper;

    @Autowired
    private TeamMemberMapper teamMemberMapper;

    @Autowired
    private TeamJoinRequestMapper teamJoinRequestMapper;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private long createTeam(String token, Map<String, Object> body) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    @Test
    void open_password_approval_remove_leave_dissolve_and_interactions() throws Exception {
        String leaderToken = registerFresh();
        String u1Token = registerFresh();
        String u2Token = registerFresh();
        String strangerToken = registerFresh();
        completeOnboarding(leaderToken);
        completeOnboarding(u1Token);
        completeOnboarding(u2Token);
        completeOnboarding(strangerToken);
        long leaderId = getUserId(leaderToken);
        long u1Id = getUserId(u1Token);
        long u2Id = getUserId(u2Token);

        // 1. OPEN 队伍：直接加入 + 队长不能退队 + 队员退出
        long openTeamId = createTeam(leaderToken, Map.of(
                "title", "自由队", "visibility", "PUBLIC", "joinType", "OPEN"));
        mockMvc.perform(post("/api/teams/" + openTeamId + "/join")
                        .header("Authorization", "Bearer " + u1Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.myRole").value("MEMBER"))
                .andExpect(jsonPath("$.data.memberCount").value(2));
        long openConvId = conversationService.findTeamConversationId(openTeamId);
        assertTrue(conversationService.isMember(openConvId, u1Id));

        // 队长退队 -> 41007
        mockMvc.perform(delete("/api/teams/" + openTeamId + "/members/me")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(41007));

        // u1 主动退出 -> 移出群聊
        mockMvc.perform(delete("/api/teams/" + openTeamId + "/members/me")
                        .header("Authorization", "Bearer " + u1Token))
                .andExpect(status().isOk());
        assertFalse(conversationService.isMember(openConvId, u1Id));

        // 2. PASSWORD 队伍：错密码 41006 / 对密码加入
        long pwdTeamId = createTeam(leaderToken, Map.of(
                "title", "密码队", "visibility", "PUBLIC", "joinType", "PASSWORD", "password", "secret99"));
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/join")
                        .header("Authorization", "Bearer " + u1Token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("password", "wrong11"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(41006));
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/join")
                        .header("Authorization", "Bearer " + u1Token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("password", "secret99"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.memberCount").value(2));

        // 点赞/收藏幂等与通知 + 我的点赞/收藏队伍
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/like").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.likeCount").value(1));
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/like").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.likeCount").value(1));
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/favorite").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.favoriteCount").value(1));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, leaderId).eq(Notification::getType, "TEAM_LIKE")));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, leaderId).eq(Notification::getType, "TEAM_FAVORITE")));

        mockMvc.perform(get("/api/me/liked/teams").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1));
        mockMvc.perform(get("/api/me/favorites/teams").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1));

        // 队长移除 u1 -> 通知 TEAM_REMOVED 且移出群聊
        long pwdConvId = conversationService.findTeamConversationId(pwdTeamId);
        mockMvc.perform(delete("/api/teams/" + pwdTeamId + "/members/" + u1Id)
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        assertFalse(conversationService.isMember(pwdConvId, u1Id));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, u1Id).eq(Notification::getType, "TEAM_REMOVED")));

        // 3. APPROVAL 队伍：申请 -> 撤回 -> 再申请 -> 拒绝 -> 再申请 -> 同意 -> 解散
        long apprTeamId = createTeam(leaderToken, Map.of(
                "title", "审核队", "visibility", "PUBLIC", "joinType", "APPROVAL", "joinQuestion", "你跑过几次？"));
        // 调直接 join 报错
        mockMvc.perform(post("/api/teams/" + apprTeamId + "/join").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isBadRequest());

        MvcResult r1 = mockMvc.perform(post("/api/teams/" + apprTeamId + "/join-requests")
                        .header("Authorization", "Bearer " + u2Token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("answer", "第一次"))))
                .andExpect(status().isOk())
                .andReturn();
        long reqId1 = objectMapper.readTree(r1.getResponse().getContentAsString()).path("data").path("id").asLong();
        // 撤回
        mockMvc.perform(delete("/api/teams/" + apprTeamId + "/join-requests/" + reqId1)
                        .header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk());

        // 再申请 -> 拒绝 -> 收到 TEAM_REJECTED
        MvcResult r2 = mockMvc.perform(post("/api/teams/" + apprTeamId + "/join-requests")
                        .header("Authorization", "Bearer " + u2Token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("answer", "第二次"))))
                .andExpect(status().isOk())
                .andReturn();
        long reqId2 = objectMapper.readTree(r2.getResponse().getContentAsString()).path("data").path("id").asLong();
        mockMvc.perform(post("/api/teams/" + apprTeamId + "/join-requests/" + reqId2 + "/reject")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, u2Id).eq(Notification::getType, "TEAM_REJECTED")));

        // 再申请 -> 队长审批同意 -> 入队进群聊 + 收到 TEAM_APPROVED
        MvcResult r3 = mockMvc.perform(post("/api/teams/" + apprTeamId + "/join-requests")
                        .header("Authorization", "Bearer " + u2Token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("answer", "第三次很诚恳"))))
                .andExpect(status().isOk())
                .andReturn();
        long reqId3 = objectMapper.readTree(r3.getResponse().getContentAsString()).path("data").path("id").asLong();
        mockMvc.perform(post("/api/teams/" + apprTeamId + "/join-requests/" + reqId3 + "/approve")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, u2Id).eq(Notification::getType, "TEAM_APPROVED")));
        long apprConvId = conversationService.findTeamConversationId(apprTeamId);
        assertTrue(conversationService.isMember(apprConvId, u2Id));

        // 队长解散审核队 -> 原成员 u2 收到 TEAM_DISSOLVED，群聊保留，原成员可见 dissolved=true，陌生人 404
        mockMvc.perform(post("/api/teams/" + apprTeamId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, u2Id).eq(Notification::getType, "TEAM_DISSOLVED")));
        assertTrue(conversationService.isMember(apprConvId, u2Id));
        mockMvc.perform(get("/api/teams/" + apprTeamId).header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.dissolved").value(true));
        mockMvc.perform(get("/api/teams/" + apprTeamId).header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40404));

        // 解散密码队 -> 我的点赞/收藏队伍自动过滤
        mockMvc.perform(post("/api/teams/" + pwdTeamId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/me/liked/teams").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
        mockMvc.perform(get("/api/me/favorites/teams").header("Authorization", "Bearer " + u2Token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));

        // 过期队伍加入 -> TEAM_ENDED (41002)
        Team endedPatch = new Team();
        endedPatch.setId(openTeamId);
        endedPatch.setEventTime(LocalDateTime.now(ZoneOffset.UTC).minusHours(2));
        teamMapper.updateById(endedPatch);
        mockMvc.perform(post("/api/teams/" + openTeamId + "/join").header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(41002));
    }

    @Test
    void concurrent_join_never_exceeds_max_members() throws Exception {
        String leaderToken = registerFresh();
        completeOnboarding(leaderToken);
        long teamId = createTeam(leaderToken, Map.of(
                "title", "限量3人队", "visibility", "PUBLIC", "joinType", "OPEN", "maxMembers", 3));

        int contenders = 5;
        List<String> tokens = new ArrayList<>();
        for (int i = 0; i < contenders; i++) {
            String t = registerFresh();
            completeOnboarding(t);
            tokens.add(t);
        }

        ExecutorService pool = Executors.newFixedThreadPool(contenders);
        CountDownLatch ready = new CountDownLatch(contenders);
        CountDownLatch go = new CountDownLatch(1);
        AtomicInteger successCount = new AtomicInteger();
        List<Future<Integer>> futures = new ArrayList<>();
        for (String token : tokens) {
            Callable<Integer> task = () -> {
                ready.countDown();
                go.await();
                int status = mockMvc.perform(post("/api/teams/" + teamId + "/join")
                                .header("Authorization", "Bearer " + token))
                        .andReturn().getResponse().getStatus();
                if (status == 200) {
                    successCount.incrementAndGet();
                }
                return status;
            };
            futures.add(pool.submit(task));
        }
        ready.await();
        go.countDown();
        for (Future<Integer> f : futures) {
            f.get();
        }
        pool.shutdown();

        // 使用 Redisson Watchdog 锁（等待 3s），空位应被并发填满且绝不能超员
        int finalCount = teamMemberMapper.countByTeamId(teamId);
        assertEquals(3, finalCount, "最终人数应恰好等于 maxMembers=3，实际=" + finalCount);
        assertEquals(2, successCount.get());

        // 串行补满到 3 人后，第 4 人必须被 TEAM_FULL (41001) 拒绝
        int lastRejectedCode = 0;
        for (String token : tokens) {
            MvcResult res = mockMvc.perform(post("/api/teams/" + teamId + "/join")
                            .header("Authorization", "Bearer " + token))
                    .andReturn();
            int code = objectMapper.readTree(res.getResponse().getContentAsString()).path("code").asInt();
            if (code == 41001) {
                lastRejectedCode = code;
            }
        }
        assertEquals(3, teamMemberMapper.countByTeamId(teamId));
        assertEquals(41001, lastRejectedCode);
    }

    @Test
    void concurrent_join_request_creates_only_one_pending() throws Exception {
        String leaderToken = registerFresh();
        String applicantToken = registerFresh();
        completeOnboarding(leaderToken);
        completeOnboarding(applicantToken);
        long applicantId = getUserId(applicantToken);
        long teamId = createTeam(leaderToken, Map.of(
                "title", "审核防重队", "visibility", "PUBLIC",
                "joinType", "APPROVAL", "joinQuestion", "你是谁？"));

        int attempts = 5;
        ExecutorService pool = Executors.newFixedThreadPool(attempts);
        CountDownLatch ready = new CountDownLatch(attempts);
        CountDownLatch go = new CountDownLatch(1);
        AtomicInteger successCount = new AtomicInteger();
        List<Future<Integer>> futures = new ArrayList<>();
        for (int i = 0; i < attempts; i++) {
            final int idx = i;
            futures.add(pool.submit(() -> {
                ready.countDown();
                go.await();
                int status = mockMvc.perform(post("/api/teams/" + teamId + "/join-requests")
                                .header("Authorization", "Bearer " + applicantToken)
                                .contentType(MediaType.APPLICATION_JSON)
                                .content(objectMapper.writeValueAsString(Map.of("answer", "并发答案" + idx))))
                        .andReturn().getResponse().getStatus();
                if (status == 200) {
                    successCount.incrementAndGet();
                }
                return status;
            }));
        }
        ready.await();
        go.countDown();
        for (Future<Integer> f : futures) {
            f.get();
        }
        pool.shutdown();

        assertEquals(1, successCount.get());
        Long pendingRows = teamJoinRequestMapper.selectCount(new LambdaQueryWrapper<TeamJoinRequest>()
                .eq(TeamJoinRequest::getTeamId, teamId)
                .eq(TeamJoinRequest::getUserId, applicantId)
                .eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name()));
        assertEquals(1L, pendingRows);
    }
}
