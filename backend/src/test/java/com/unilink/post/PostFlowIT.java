package com.unilink.post;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.post.entity.Post;
import com.unilink.post.entity.PostVisibleUser;
import com.unilink.post.mapper.PostMapper;
import com.unilink.post.mapper.PostVisibleUserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class PostFlowIT extends AbstractIntegrationTest {

    @Autowired
    private FriendshipMapper friendshipMapper;

    @Autowired
    private PostVisibleUserMapper postVisibleUserMapper;

    @Autowired
    private PostMapper postMapper;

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

    @Test
    void publish_text_and_image_only_and_list_my_posts() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        String publicBody = objectMapper.writeValueAsString(Map.of(
                "content", "今天杭州天气真好",
                "imageUrls", List.of("/uploads/post/a.png", "/uploads/post/b.jpg"),
                "visibility", "PUBLIC"
        ));
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(publicBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(0))
                .andExpect(jsonPath("$.data.content").value("今天杭州天气真好"))
                .andExpect(jsonPath("$.data.images.length()").value(2))
                .andExpect(jsonPath("$.data.isAuthor").value(true));

        String imageOnlyPrivate = objectMapper.writeValueAsString(Map.of(
                "content", "   ",
                "imageUrls", List.of("/uploads/post/only.png"),
                "visibility", "PRIVATE",
                "expiresAt", LocalDateTime.now(ZoneOffset.UTC).plusHours(2).toString() + "Z"
        ));
        MvcResult privateRes = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(imageOnlyPrivate))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content").value(""))
                .andExpect(jsonPath("$.data.visibility").value("PRIVATE"))
                .andExpect(jsonPath("$.data.expired").value(false))
                .andReturn();
        long privatePostId = objectMapper.readTree(privateRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        // 人为设为已过期，作者在「我的动态」中仍可见且 expired=true
        Post patch = new Post();
        patch.setId(privatePostId);
        patch.setExpiresAt(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(1));
        postMapper.updateById(patch);

        mockMvc.perform(get("/api/me/posts")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(2))
                .andExpect(jsonPath("$.data.list[0].visibility").value("PRIVATE"))
                .andExpect(jsonPath("$.data.list[0].expired").value(true));
    }

    @Test
    void publish_validation_failures() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        // 空内容且无图
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "   "))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));

        // 超 9 张图
        List<String> tenImages = List.of("/uploads/p1.png", "/uploads/p2.png", "/uploads/p3.png",
                "/uploads/p4.png", "/uploads/p5.png", "/uploads/p6.png", "/uploads/p7.png",
                "/uploads/p8.png", "/uploads/p9.png", "/uploads/p10.png");
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("imageUrls", tenImages))))
                .andExpect(status().isBadRequest());

        // 非法图片 URL
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("imageUrls", List.of("http://evil.com/a.png")))))
                .andExpect(status().isBadRequest());
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("imageUrls", List.of("/uploads/../secret.png")))))
                .andExpect(status().isBadRequest());

        // 超 2000 字
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "a".repeat(2001)))))
                .andExpect(status().isBadRequest());

        // 过期时间早于当前
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "已过期",
                                "expiresAt", LocalDateTime.now(ZoneOffset.UTC).minusMinutes(10).toString() + "Z"))))
                .andExpect(status().isBadRequest());

        // 敏感词（来自 sensitive-words.txt）
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "这里有刷单广告"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40002));
    }

    @Test
    void partial_visibility_intersects_with_current_friends() throws Exception {
        String authorToken = registerFresh();
        String friendToken = registerFresh();
        String strangerToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(friendToken);
        completeOnboarding(strangerToken);
        long authorId = getUserId(authorToken);
        long friendId = getUserId(friendToken);
        long strangerId = getUserId(strangerToken);

        // 只有陌生人 -> 400
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "部分好友",
                                "visibility", "PARTIAL",
                                "visibleUserIds", List.of(strangerId)))))
                .andExpect(status().isBadRequest());

        // 加好友后同时传好友与陌生人，仅保存好友
        makeFriends(authorId, friendId);
        MvcResult res = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "仅好友甲可见",
                                "visibility", "PARTIAL",
                                "visibleUserIds", List.of(friendId, strangerId)))))
                .andExpect(status().isOk())
                .andReturn();
        long postId = objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
        List<PostVisibleUser> saved = postVisibleUserMapper.selectList(
                new LambdaQueryWrapper<PostVisibleUser>().eq(PostVisibleUser::getPostId, postId));
        assertEquals(1, saved.size());
        assertEquals(friendId, saved.get(0).getUserId());
    }

    @Test
    void delete_checks_ownership_and_daily_limit() throws Exception {
        String authorToken = registerFresh();
        String otherToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(otherToken);

        MvcResult created = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "第 1 条"))))
                .andExpect(status().isOk())
                .andReturn();
        long postId = objectMapper.readTree(created.getResponse().getContentAsString()).path("data").path("id").asLong();

        // 非作者删除 -> 404
        mockMvc.perform(delete("/api/posts/" + postId)
                        .header("Authorization", "Bearer " + otherToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40402));

        // 作者删除 -> 200，且我的动态不再包含
        mockMvc.perform(delete("/api/posts/" + postId)
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/me/posts")
                        .header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));

        // 继续发 49 条凑满 50 条，第 51 条返回 429 30003
        for (int i = 2; i <= 50; i++) {
            mockMvc.perform(post("/api/posts")
                            .header("Authorization", "Bearer " + authorToken)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(Map.of("content", "第 " + i + " 条"))))
                    .andExpect(status().isOk());
        }
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "第 51 条"))))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(30003));
        assertTrue(postMapper.selectById(postId).getDeleted());
    }
}
