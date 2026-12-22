package com.unilink.post;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Block;
import com.unilink.friend.mapper.BlockMapper;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import com.unilink.post.mapper.PostMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class CommentFlowIT extends AbstractIntegrationTest {

    @Autowired
    private NotificationMapper notificationMapper;

    @Autowired
    private PostMapper postMapper;

    @Autowired
    private BlockMapper blockMapper;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private long createPost(String token, String content) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", content, "visibility", "PUBLIC"))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    @Test
    void two_level_comments_notifications_and_cascade_soft_delete() throws Exception {
        String authorToken = registerFresh();
        String userBToken = registerFresh();
        String userCToken = registerFresh();
        String strangerToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(userBToken);
        completeOnboarding(userCToken);
        completeOnboarding(strangerToken);
        long authorId = getUserId(authorToken);
        long userBId = getUserId(userBToken);
        long userCId = getUserId(userCToken);
        long strangerId = getUserId(strangerToken);

        long post1 = createPost(authorToken, "帖子一");
        long post2 = createPost(authorToken, "帖子二");

        // B 发一级评论 -> 作者收到 POST_COMMENT
        MvcResult rootRes = mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userBToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "一级评论"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content").value("一级评论"))
                .andReturn();
        long rootId = objectMapper.readTree(rootRes.getResponse().getContentAsString()).path("data").path("id").asLong();
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_COMMENT")));

        // 作者自评 -> 不给自己发 POST_COMMENT
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "作者补充"))))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_COMMENT")));

        // C 回复 B 的一级评论（缺省 replyToUserId = B）-> B 收到 POST_REPLY
        MvcResult reply1Res = mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "回复B-1", "rootId", rootId))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.rootId").value(rootId))
                .andExpect(jsonPath("$.data.replyToUserId").value(userBId))
                .andReturn();
        long reply1Id = objectMapper.readTree(reply1Res.getResponse().getContentAsString()).path("data").path("id").asLong();
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, userBId)
                .eq(Notification::getType, "POST_REPLY")));

        // B 回复 C -> C 收到 POST_REPLY
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userBToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "回复C-2", "rootId", rootId, "replyToUserId", userCId))))
                .andExpect(status().isOk());
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, userCId)
                .eq(Notification::getType, "POST_REPLY")));

        // 再加 2 条回复，验证一级评论列表只返回前 3 条 topReplies，但 replyCount=4
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "回复B-3", "rootId", rootId))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "回复B-4", "rootId", rootId))))
                .andExpect(status().isOk());

        // C 回复自己 -> 不发通知
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, userCId)
                .eq(Notification::getType, "POST_REPLY")));

        // 归属校验：跨帖 rootId、对二级评论再回复、非法 replyToUserId
        mockMvc.perform(post("/api/posts/" + post2 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "跨帖", "rootId", rootId))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "三级回复", "rootId", reply1Id))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/posts/" + post1 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "无关用户", "rootId", rootId, "replyToUserId", strangerId))))
                .andExpect(status().isBadRequest());

        // 一级评论列表与二级回复全量分页
        mockMvc.perform(get("/api/posts/" + post1 + "/comments").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(2))
                .andExpect(jsonPath("$.data.list[0].replyCount").value(4))
                .andExpect(jsonPath("$.data.list[0].topReplies.length()").value(3));
        mockMvc.perform(get("/api/posts/" + post1 + "/comments/" + rootId + "/replies")
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(4));

        // 此时总评论数 = 2 个一级 + 4 个二级 = 6
        assertEquals(6, postMapper.selectById(post1).getCommentCount());

        // 陌生人无权删评 -> 403
        mockMvc.perform(delete("/api/posts/" + post1 + "/comments/" + reply1Id)
                        .header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isForbidden());

        // C 删除自己的二级回复 -> commentCount 6 -> 5；重复删除幂等仍为 5
        mockMvc.perform(delete("/api/posts/" + post1 + "/comments/" + reply1Id)
                        .header("Authorization", "Bearer " + userCToken))
                .andExpect(status().isOk());
        mockMvc.perform(delete("/api/posts/" + post1 + "/comments/" + reply1Id)
                        .header("Authorization", "Bearer " + userCToken))
                .andExpect(status().isOk());
        assertEquals(5, postMapper.selectById(post1).getCommentCount());

        // 动态作者删除一级评论 rootId -> 级联软删剩余 3 条二级回复，commentCount 5 -> 1
        mockMvc.perform(delete("/api/posts/" + post1 + "/comments/" + rootId)
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        assertEquals(1, postMapper.selectById(post1).getCommentCount());
        // 再次删除 rootId 幂等仍为 1
        mockMvc.perform(delete("/api/posts/" + post1 + "/comments/" + rootId)
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        assertEquals(1, postMapper.selectById(post1).getCommentCount());

        // 拉黑后评论互不可见
        Block block = new Block();
        block.setBlockerId(userBId);
        block.setBlockedId(userCId);
        block.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        blockMapper.insert(block);
        mockMvc.perform(post("/api/posts/" + post2 + "/comments")
                        .header("Authorization", "Bearer " + userCToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "C 的评论"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/posts/" + post2 + "/comments").header("Authorization", "Bearer " + userBToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }
}
