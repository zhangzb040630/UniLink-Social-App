package com.unilink.post;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Block;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.BlockMapper;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.post.entity.Post;
import com.unilink.post.mapper.PostMapper;
import com.unilink.post.service.FeedCacheEvictor;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class PostVisibilityIT extends AbstractIntegrationTest {

    @Autowired
    private FriendshipMapper friendshipMapper;

    @Autowired
    private BlockMapper blockMapper;

    @Autowired
    private PostMapper postMapper;

    @Autowired
    private UserMapper userMapper;

    @Autowired
    private FeedCacheEvictor feedCacheEvictor;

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

    private void unfriend(long u1, long u2) {
        friendshipMapper.delete(new LambdaQueryWrapper<Friendship>()
                .eq(Friendship::getUserAId, Math.min(u1, u2))
                .eq(Friendship::getUserBId, Math.max(u1, u2)));
    }

    private void block(long blocker, long blocked) {
        Block b = new Block();
        b.setBlockerId(blocker);
        b.setBlockedId(blocked);
        b.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        blockMapper.insert(b);
    }

    private long createPost(String token, Map<String, Object> body) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("id").asLong();
    }

    private Set<Long> fetchFeedIds(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/plaza/posts")
                        .header("Authorization", "Bearer " + token))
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
    void visibility_matrix_across_author_friend_stranger_and_unfriended_user() throws Exception {
        String tokenA = registerFresh();
        String tokenB = registerFresh(); // 好友
        String tokenC = registerFresh(); // 陌生人
        String tokenD = registerFresh(); // 先好友后解除
        completeOnboarding(tokenA);
        completeOnboarding(tokenB);
        completeOnboarding(tokenC);
        completeOnboarding(tokenD);
        long idA = getUserId(tokenA);
        long idB = getUserId(tokenB);
        long idC = getUserId(tokenC);
        long idD = getUserId(tokenD);

        makeFriends(idA, idB);
        makeFriends(idA, idD);

        long publicPost = createPost(tokenA, Map.of("content", "公开帖", "visibility", "PUBLIC"));
        long friendsPost = createPost(tokenA, Map.of("content", "仅好友帖", "visibility", "FRIENDS"));
        long partialPost = createPost(tokenA, Map.of(
                "content", "指定 D 可见", "visibility", "PARTIAL", "visibleUserIds", List.of(idD)));
        long privatePost = createPost(tokenA, Map.of("content", "私密帖", "visibility", "PRIVATE"));
        long expiredPost = createPost(tokenA, Map.of(
                "content", "即将过期帖", "visibility", "PUBLIC",
                "expiresAt", LocalDateTime.now(ZoneOffset.UTC).plusHours(1).toString() + "Z"));

        // 设为过期并失效缓存
        Post expiredPatch = new Post();
        expiredPatch.setId(expiredPost);
        expiredPatch.setExpiresAt(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(5));
        postMapper.updateById(expiredPatch);
        feedCacheEvictor.evictAll();

        // A 自己的广场流：可见 public/friends/partial，排除 private 和 expired
        Set<Long> feedA = fetchFeedIds(tokenA);
        assertTrue(feedA.contains(publicPost));
        assertTrue(feedA.contains(friendsPost));
        assertTrue(feedA.contains(partialPost));
        assertFalse(feedA.contains(privatePost));
        assertFalse(feedA.contains(expiredPost));
        // A 详情可见 private 和 expired
        mockMvc.perform(get("/api/posts/" + privatePost).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/posts/" + expiredPost).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.expired").value(true));

        // B（好友）：可见 public/friends，不可见 partial/private/expired
        Set<Long> feedB = fetchFeedIds(tokenB);
        assertTrue(feedB.contains(publicPost));
        assertTrue(feedB.contains(friendsPost));
        assertFalse(feedB.contains(partialPost));
        assertFalse(feedB.contains(privatePost));
        assertFalse(feedB.contains(expiredPost));
        mockMvc.perform(get("/api/posts/" + partialPost).header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));
        mockMvc.perform(get("/api/posts/" + expiredPost).header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // C（陌生人）：只见 public
        Set<Long> feedC = fetchFeedIds(tokenC);
        assertTrue(feedC.contains(publicPost));
        assertFalse(feedC.contains(friendsPost));
        assertFalse(feedC.contains(partialPost));
        mockMvc.perform(get("/api/posts/" + friendsPost).header("Authorization", "Bearer " + tokenC))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // D（好友且在指定名单）：可见 partial；解除好友后流与详情均不可见
        Set<Long> feedDBefore = fetchFeedIds(tokenD);
        assertTrue(feedDBefore.contains(partialPost));
        mockMvc.perform(get("/api/posts/" + partialPost).header("Authorization", "Bearer " + tokenD))
                .andExpect(status().isOk());

        unfriend(idA, idD);
        feedCacheEvictor.evict(idD);
        Set<Long> feedDAfter = fetchFeedIds(tokenD);
        assertFalse(feedDAfter.contains(partialPost));
        assertFalse(feedDAfter.contains(friendsPost));
        mockMvc.perform(get("/api/posts/" + partialPost).header("Authorization", "Bearer " + tokenD))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // C 拉黑 A 后，双向流与详情均不可见
        long postByC = createPost(tokenC, Map.of("content", "C 的公开帖", "visibility", "PUBLIC"));
        block(idC, idA);
        feedCacheEvictor.evictAll();
        assertFalse(fetchFeedIds(tokenC).contains(publicPost));
        assertFalse(fetchFeedIds(tokenA).contains(postByC));
        mockMvc.perform(get("/api/posts/" + publicPost).header("Authorization", "Bearer " + tokenC))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));
        mockMvc.perform(get("/api/posts/" + postByC).header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));

        // A 被封禁后，B 看不到 A 的公开帖
        User banPatch = new User();
        banPatch.setId(idA);
        banPatch.setStatus("BANNED");
        userMapper.updateById(banPatch);
        feedCacheEvictor.evictAll();
        assertFalse(fetchFeedIds(tokenB).contains(publicPost));
        mockMvc.perform(get("/api/posts/" + publicPost).header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(30001));
    }
}
