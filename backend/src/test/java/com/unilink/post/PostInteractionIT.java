package com.unilink.post;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class PostInteractionIT extends AbstractIntegrationTest {

    @Autowired
    private NotificationMapper notificationMapper;

    @Autowired
    private FriendshipMapper friendshipMapper;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private long createPost(String token, String content, String visibility) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", content, "visibility", visibility))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    @Test
    void like_and_favorite_are_idempotent_and_notify_author_once_per_cycle() throws Exception {
        String authorToken = registerFresh();
        String viewerToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(viewerToken);
        long authorId = getUserId(authorToken);

        long postId = createPost(authorToken, "好天气", "PUBLIC");

        // 首次点赞 -> 1，发通知
        mockMvc.perform(post("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.liked").value(true))
                .andExpect(jsonPath("$.data.likeCount").value(1));
        // 重复点赞 -> 仍为 1，不重复通知
        mockMvc.perform(post("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.liked").value(true))
                .andExpect(jsonPath("$.data.likeCount").value(1));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_LIKE")));

        // 取消再赞 -> 计数 0 -> 1，再次通知
        mockMvc.perform(delete("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.liked").value(false))
                .andExpect(jsonPath("$.data.likeCount").value(0));
        mockMvc.perform(post("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.likeCount").value(1));
        assertEquals(2L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_LIKE")));

        // 收藏 / 重复收藏 / 查询我的点赞与收藏
        mockMvc.perform(post("/api/posts/" + postId + "/favorite").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.favorited").value(true))
                .andExpect(jsonPath("$.data.favoriteCount").value(1));
        mockMvc.perform(post("/api/posts/" + postId + "/favorite").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.favoriteCount").value(1));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_FAVORITE")));

        mockMvc.perform(get("/api/me/liked/posts").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].id").value(postId))
                .andExpect(jsonPath("$.data.list[0].likedAt").isNotEmpty());
        mockMvc.perform(get("/api/me/favorites/posts").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.list[0].id").value(postId))
                .andExpect(jsonPath("$.data.list[0].favoritedAt").isNotEmpty());

        // 作者赞自己 / 收藏自己：计数正常但不发通知
        mockMvc.perform(post("/api/posts/" + postId + "/like").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.likeCount").value(2));
        mockMvc.perform(post("/api/posts/" + postId + "/favorite").header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.favoriteCount").value(2));
        assertEquals(2L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_LIKE")));
        assertEquals(1L, notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, authorId)
                .eq(Notification::getType, "POST_FAVORITE")));

        // 取消收藏
        mockMvc.perform(delete("/api/posts/" + postId + "/favorite").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.favorited").value(false))
                .andExpect(jsonPath("$.data.favoriteCount").value(1));
        mockMvc.perform(get("/api/me/favorites/posts").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));

        // 删帖后，点赞列表自动过滤
        mockMvc.perform(delete("/api/posts/" + postId).header("Authorization", "Bearer " + authorToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/me/liked/posts").header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }

    @Test
    void invisible_post_cannot_be_liked_and_unfriend_filters_liked_list() throws Exception {
        String authorToken = registerFresh();
        String friendToken = registerFresh();
        String strangerToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(friendToken);
        completeOnboarding(strangerToken);
        long authorId = getUserId(authorToken);
        long friendId = getUserId(friendToken);

        Friendship f = new Friendship();
        f.setUserAId(Math.min(authorId, friendId));
        f.setUserBId(Math.max(authorId, friendId));
        f.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        friendshipMapper.insert(f);

        long friendsPost = createPost(authorToken, "仅好友", "FRIENDS");

        // 陌生人点赞 -> 404
        mockMvc.perform(post("/api/posts/" + friendsPost + "/like").header("Authorization", "Bearer " + strangerToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // 好友点赞成功 -> 解除好友后列表自动过滤
        mockMvc.perform(post("/api/posts/" + friendsPost + "/like").header("Authorization", "Bearer " + friendToken))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/me/liked/posts").header("Authorization", "Bearer " + friendToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1));

        friendshipMapper.delete(new LambdaQueryWrapper<Friendship>()
                .eq(Friendship::getUserAId, Math.min(authorId, friendId))
                .eq(Friendship::getUserBId, Math.max(authorId, friendId)));
        mockMvc.perform(get("/api/me/liked/posts").header("Authorization", "Bearer " + friendToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }
}
