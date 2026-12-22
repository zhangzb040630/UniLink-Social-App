package com.unilink.admin;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class ReportAdminIT extends AbstractIntegrationTest {

    private JsonNode readData(MvcResult res) throws Exception {
        return objectMapper.readTree(res.getResponse().getContentAsString(StandardCharsets.UTF_8)).path("data");
    }

    private String loginToken(String username, String password) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "username", username, "password", password))))
                .andExpect(status().isOk())
                .andReturn();
        return readData(res).path("token").asText();
    }

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return readData(res).path("id").asLong();
    }

    private long createPost(String token, String content, String visibility) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", content,
                                "visibility", visibility))))
                .andExpect(status().isOk())
                .andReturn();
        return readData(res).path("id").asLong();
    }

    private long createComment(String token, long postId, String content, Long rootId) throws Exception {
        Map<String, Object> body = rootId == null
                ? Map.of("content", content)
                : Map.of("content", content, "rootId", rootId);
        MvcResult res = mockMvc.perform(post("/api/posts/" + postId + "/comments")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return readData(res).path("id").asLong();
    }

    private long createTeam(String token, String title, String visibility) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/teams")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "title", title,
                                "visibility", visibility,
                                "joinType", "OPEN"))))
                .andExpect(status().isOk())
                .andReturn();
        return readData(res).path("id").asLong();
    }

    private long submitReport(String token, String targetType, long targetId, String reason, String description)
            throws Exception {
        MvcResult res = mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", targetType,
                                "targetId", targetId,
                                "reason", reason,
                                "description", description))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("PENDING"))
                .andReturn();
        return readData(res).path("id").asLong();
    }

    private boolean hasNotificationType(String token, String type, long targetId) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/notifications?page=1&pageSize=50")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        for (JsonNode item : readData(res).path("list")) {
            if (type.equals(item.path("type").asText()) && targetId == item.path("targetId").asLong()) {
                return true;
            }
        }
        return false;
    }

    private long getFirstPresetTagId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/tags")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        for (JsonNode tag : readData(res)) {
            if (tag.path("isPreset").asBoolean()) {
                return tag.path("id").asLong();
            }
        }
        throw new IllegalStateException("未找到预设标签");
    }

    @Test
    void report_validation_duplicate_and_invisible_target() throws Exception {
        String reporterToken = registerFresh();
        String targetToken = registerFresh();
        String blockedToken = registerFresh();
        completeOnboarding(reporterToken);
        completeOnboarding(targetToken);
        completeOnboarding(blockedToken);
        long reporterId = getUserId(reporterToken);
        long targetId = getUserId(targetToken);
        long blockedId = getUserId(blockedToken);

        // 举报自己 -> 400
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "USER", "targetId", reporterId, "reason", "SPAM"))))
                .andExpect(status().isBadRequest());

        // 举报可见用户成功；重复举报 -> 409 (60001)
        submitReport(reporterToken, "USER", targetId, "ABUSE", "测试举报用户");
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "USER", "targetId", targetId, "reason", "ABUSE"))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(60001));

        // 互相拉黑 -> 404 防探测
        mockMvc.perform(post("/api/blocks/" + blockedId)
                        .header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "USER", "targetId", blockedId, "reason", "SPAM"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40401));

        // 举报他人私密动态 -> 404
        long privatePostId = createPost(targetToken, "私密动态-" + targetId, "PRIVATE");
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "POST", "targetId", privatePostId, "reason", "SPAM"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // 举报非好友私密队伍 -> 404
        long privateTeamId = createTeam(targetToken, "私密队伍-" + targetId, "PRIVATE");
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "TEAM", "targetId", privateTeamId, "reason", "FRAUD"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40404));

        // 举报已删除评论 -> 404
        long pubPostId = createPost(targetToken, "公开评论测试动态-" + targetId, "PUBLIC");
        long deletedCommentId = createComment(reporterToken, pubPostId, "待删除评论", null);
        mockMvc.perform(delete("/api/posts/" + pubPostId + "/comments/" + deletedCommentId)
                        .header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/reports")
                        .header("Authorization", "Bearer " + reporterToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "targetType", "COMMENT", "targetId", deletedCommentId, "reason", "ABUSE"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40403));
    }

    @Test
    void non_admin_forbidden_and_admin_handle_all_actions() throws Exception {
        String reporterToken = registerFresh();
        String authorToken = registerFresh();
        String memberToken = registerFresh();
        String postBanAuthorToken = registerFresh();
        completeOnboarding(reporterToken);
        completeOnboarding(authorToken);
        completeOnboarding(memberToken);
        completeOnboarding(postBanAuthorToken);

        // 普通用户访问管理后台 -> 403
        mockMvc.perform(get("/api/admin/overview").header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40300));
        mockMvc.perform(get("/api/admin/reports").header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(post("/api/admin/users/" + getUserId(authorToken) + "/ban")
                        .header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isForbidden());

        String adminToken = loginToken("admin", "Admin@123456");
        long adminId = getUserId(adminToken);

        // 不能封禁管理员 -> 403 (60003)
        mockMvc.perform(post("/api/admin/users/" + adminId + "/ban")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(60003));

        String kw = "管理核验" + System.nanoTime();
        long postToDismiss = createPost(authorToken, kw + "-忽略", "PUBLIC");
        long postToDelete = createPost(authorToken, kw + "-删动态", "PUBLIC");
        long commentPost = createPost(authorToken, kw + "-删评论", "PUBLIC");
        long rootCommentId = createComment(authorToken, commentPost, "一级举报评论", null);
        createComment(memberToken, commentPost, "二级级联回复", rootCommentId);
        long teamId = createTeam(authorToken, kw + "-解散队", "PUBLIC");
        mockMvc.perform(post("/api/teams/" + teamId + "/join")
                        .header("Authorization", "Bearer " + memberToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isOk());
        long postToBanAuthor = createPost(postBanAuthorToken, kw + "-封作者", "PUBLIC");

        long repDismiss = submitReport(reporterToken, "POST", postToDismiss, "OTHER", "无害内容");
        long repDeletePost = submitReport(reporterToken, "POST", postToDelete, "SPAM", "广告动态");
        long repDeleteComment = submitReport(reporterToken, "COMMENT", rootCommentId, "ABUSE", "不当评论");
        long repDissolveTeam = submitReport(reporterToken, "TEAM", teamId, "FRAUD", "疑似诈骗");
        long repBanAuthor = submitReport(reporterToken, "POST", postToBanAuthor, "ADULT", "违规作者");

        // 管理后台总览
        MvcResult overviewRes = mockMvc.perform(get("/api/admin/overview")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode overview = readData(overviewRes);
        assertThat(overview.path("userCount").asLong()).isGreaterThanOrEqualTo(4);
        assertThat(overview.path("postCount").asLong()).isGreaterThanOrEqualTo(4);
        assertThat(overview.path("teamCount").asLong()).isGreaterThanOrEqualTo(1);
        assertThat(overview.path("pendingReportCount").asLong()).isGreaterThanOrEqualTo(5);

        // 非法动作组合 -> 400，且状态仍为 PENDING
        mockMvc.perform(post("/api/admin/reports/" + repDeletePost + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DISSOLVE_TEAM"))))
                .andExpect(status().isBadRequest());

        // 1. DISMISS + 重复处理 409 (60002)
        mockMvc.perform(post("/api/admin/reports/" + repDismiss + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DISMISS"))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/admin/reports/" + repDismiss + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DISMISS"))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(60002));

        // 2. DELETE_CONTENT (POST) -> 普通用户 404，后台可见 deleted=true
        mockMvc.perform(post("/api/admin/reports/" + repDeletePost + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DELETE_CONTENT"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/posts/" + postToDelete).header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isNotFound());
        MvcResult adminPostsRes = mockMvc.perform(get("/api/admin/posts?keyword=" + kw + "-删动态")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode deletedPostList = readData(adminPostsRes).path("list");
        assertThat(deletedPostList).hasSize(1);
        assertThat(deletedPostList.get(0).path("deleted").asBoolean()).isTrue();

        // 3. DELETE_CONTENT (COMMENT) -> 级联软删二级回复，commentCount 扣减 2 为 0
        mockMvc.perform(post("/api/admin/reports/" + repDeleteComment + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DELETE_CONTENT"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/posts/" + commentPost).header("Authorization", "Bearer " + reporterToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.commentCount").value(0));

        // 4. DISSOLVE_TEAM -> 队伍已解散，成员收到 TEAM_DISSOLVED
        mockMvc.perform(post("/api/admin/reports/" + repDissolveTeam + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "DISSOLVE_TEAM"))))
                .andExpect(status().isOk());
        assertThat(hasNotificationType(memberToken, "TEAM_DISSOLVED", teamId)).isTrue();

        // 5. BAN_USER (POST) -> 作者被封禁，旧 token 401
        mockMvc.perform(post("/api/admin/reports/" + repBanAuthor + "/handle")
                        .header("Authorization", "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("action", "BAN_USER"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + postBanAuthorToken))
                .andExpect(status().isUnauthorized());

        // 举报列表校验
        MvcResult reportsRes = mockMvc.perform(get("/api/admin/reports?status=HANDLED&page=1&pageSize=50")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        List<Long> handledIds = new ArrayList<>();
        for (JsonNode item : readData(reportsRes).path("list")) {
            handledIds.add(item.path("id").asLong());
        }
        assertThat(handledIds).contains(repDeletePost, repDeleteComment, repDissolveTeam, repBanAuthor);
    }

    @Test
    void ban_linkage_unban_content_mgmt_and_tag_cascade_delete() throws Exception {
        String leaderUsername = uniqueUsername();
        String leaderPhone = uniquePhone();
        String leaderToken = registerAndGetToken(leaderUsername, "Passw0rd1", leaderPhone);
        String memberToken = registerFresh();
        completeOnboarding(memberToken);

        String customTagName = "测签" + (System.nanoTime() % 100000);
        long presetTagId = getFirstPresetTagId(leaderToken);
        MvcResult tagRes = mockMvc.perform(post("/api/tags/custom")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", customTagName))))
                .andExpect(status().isOk())
                .andReturn();
        long customTagId = readData(tagRes).path("id").asLong();

        // 找到另外 2 个预设标签完成引导（带自定义标签）
        MvcResult allTagsRes = mockMvc.perform(get("/api/tags").header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isOk())
                .andReturn();
        List<Long> onboardTagIds = new ArrayList<>();
        onboardTagIds.add(customTagId);
        for (JsonNode t : readData(allTagsRes)) {
            if (t.path("isPreset").asBoolean()) {
                onboardTagIds.add(t.path("id").asLong());
            }
            if (onboardTagIds.size() == 3) {
                break;
            }
        }
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + leaderToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", onboardTagIds, "customTags", List.of(), "currentStatus", "准备测试"))))
                .andExpect(status().isOk());

        long leaderId = getUserId(leaderToken);
        long ledTeamId = createTeam(leaderToken, "封禁联动队伍-" + leaderId, "PUBLIC");
        long directDissolveTeamId = createTeam(memberToken, "直接解散队伍-" + leaderId, "PUBLIC");
        long directDeletePostId = createPost(memberToken, "直接下架动态-" + leaderId, "PUBLIC");
        mockMvc.perform(post("/api/teams/" + ledTeamId + "/join")
                        .header("Authorization", "Bearer " + memberToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isOk());

        String adminToken = loginToken("admin", "Admin@123456");

        // 管理后台用户列表可检索到手机号
        MvcResult usersRes = mockMvc.perform(get("/api/admin/users?keyword=" + leaderPhone)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        assertThat(readData(usersRes).path("list")).hasSize(1);
        assertThat(readData(usersRes).path("list").get(0).path("phone").asText()).isEqualTo(leaderPhone);

        // 封禁队长：会话失效 + 无法重登 + 队伍自动解散并通知成员
        mockMvc.perform(post("/api/admin/users/" + leaderId + "/ban")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + leaderToken))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "username", leaderUsername, "password", "Passw0rd1"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(10006));
        assertThat(hasNotificationType(memberToken, "TEAM_DISSOLVED", ledTeamId)).isTrue();

        // 解封后恢复登录
        mockMvc.perform(post("/api/admin/users/" + leaderId + "/unban")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        String newLeaderToken = loginToken(leaderUsername, "Passw0rd1");
        assertThat(newLeaderToken).isNotBlank();

        // 直接下架动态与直接解散队伍
        mockMvc.perform(delete("/api/admin/posts/" + directDeletePostId)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/posts/" + directDeletePostId)
                        .header("Authorization", "Bearer " + memberToken))
                .andExpect(status().isNotFound());

        mockMvc.perform(post("/api/admin/teams/" + directDissolveTeamId + "/dissolve")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        MvcResult teamsRes = mockMvc.perform(get("/api/admin/teams?keyword=直接解散队伍-" + leaderId)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        assertThat(readData(teamsRes).path("list").get(0).path("status").asText()).isEqualTo("DISSOLVED");

        // 标签管理：查到自定义标签且 userCount=1；删预设 400；删自定义级联删 user_tags
        MvcResult customTagsRes = mockMvc.perform(get("/api/admin/tags?onlyCustom=true&keyword=" + customTagName)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode customTagList = readData(customTagsRes).path("list");
        assertThat(customTagList).hasSize(1);
        assertThat(customTagList.get(0).path("userCount").asLong()).isEqualTo(1L);

        mockMvc.perform(delete("/api/admin/tags/" + presetTagId)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isBadRequest());

        mockMvc.perform(delete("/api/admin/tags/" + customTagId)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());

        MvcResult meAfterTagDelete = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + newLeaderToken))
                .andExpect(status().isOk())
                .andReturn();
        List<Long> remainingTagIds = new ArrayList<>();
        for (JsonNode t : readData(meAfterTagDelete).path("profile").path("tags")) {
            remainingTagIds.add(t.path("id").asLong());
        }
        assertThat(remainingTagIds).doesNotContain(customTagId);
    }
}
