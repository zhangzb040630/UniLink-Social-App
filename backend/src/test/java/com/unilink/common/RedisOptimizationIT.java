package com.unilink.common;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.admin.service.AdminQueryService;
import com.unilink.post.service.FeedCacheEvictor;
import com.unilink.user.service.TagService;
import com.unilink.user.service.UserCardAssembler;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.Duration;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class RedisOptimizationIT extends AbstractIntegrationTest {

    @Autowired
    private UserCardAssembler userCardAssembler;

    @Autowired
    private TagService tagService;

    @Autowired
    private StringRedisTemplate redis;

    private String loginToken(String username, String password) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("username", username, "password", password))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("token").asText();
    }

    @Test
    void online_map_uses_batch_pipeline_accurately() {
        long onlineUser = 999001L;
        long offlineUser = 999002L;
        redis.opsForSet().add("ws:online:" + onlineUser, "sid-1");
        redis.expire("ws:online:" + onlineUser, Duration.ofSeconds(60));

        Map<Long, Boolean> map = userCardAssembler.getOnlineMap(List.of(onlineUser, offlineUser, onlineUser));
        assertEquals(2, map.size());
        assertTrue(map.get(onlineUser));
        assertFalse(map.get(offlineUser));
    }

    @Test
    void feed_like_keeps_global_version_and_overlays_live_count() throws Exception {
        String authorToken = registerFresh();
        String viewerAToken = registerFresh();
        String likerBToken = registerFresh();
        completeOnboarding(authorToken);
        completeOnboarding(viewerAToken);
        completeOnboarding(likerBToken);

        String marker = "缓存核验" + System.nanoTime();
        MvcResult createRes = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + authorToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", marker,
                                "visibility", "PUBLIC"))))
                .andExpect(status().isOk())
                .andReturn();
        long postId = objectMapper.readTree(createRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        // Viewer A 预热动态流第 1 页缓存
        mockMvc.perform(get("/api/plaza/posts")
                        .header("Authorization", "Bearer " + viewerAToken))
                .andExpect(status().isOk());
        String globalVerBefore = redis.opsForValue().get(FeedCacheEvictor.GLOBAL_VERSION_KEY);

        // User B 点赞：不应递增全局版本号，且 Viewer A 命中缓存时仍能读到最新 likeCount=1
        mockMvc.perform(post("/api/posts/" + postId + "/like")
                        .header("Authorization", "Bearer " + likerBToken))
                .andExpect(status().isOk());
        String globalVerAfter = redis.opsForValue().get(FeedCacheEvictor.GLOBAL_VERSION_KEY);
        assertEquals(globalVerBefore, globalVerAfter, "点赞不应触发全站动态流缓存失效");

        MvcResult feedAfter = mockMvc.perform(get("/api/plaza/posts")
                        .header("Authorization", "Bearer " + viewerAToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode list = objectMapper.readTree(feedAfter.getResponse().getContentAsString())
                .path("data").path("list");
        boolean found = false;
        for (JsonNode item : list) {
            if (item.path("id").asLong() == postId) {
                found = true;
                assertEquals(1, item.path("likeCount").asInt());
                assertFalse(item.path("liked").asBoolean(), "Viewer A 自身 liked 标记应仍为 false");
            }
        }
        assertTrue(found, "第 1 页应包含刚发布的动态");
    }

    @Test
    void tag_list_and_admin_overview_are_cached_and_evicted() throws Exception {
        String userToken = registerFresh();
        completeOnboarding(userToken);
        String adminToken = loginToken("admin", "Admin@123456");

        // 全量标签缓存
        mockMvc.perform(get("/api/tags").header("Authorization", "Bearer " + userToken))
                .andExpect(status().isOk());
        assertNotNull(redis.opsForValue().get(TagService.ALL_TAGS_CACHE_KEY));

        // 创建自定义标签 -> 失效 tags:all
        String customName = "缓" + (System.nanoTime() % 10000000);
        MvcResult tagRes = mockMvc.perform(post("/api/tags/custom")
                        .header("Authorization", "Bearer " + userToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", customName))))
                .andExpect(status().isOk())
                .andReturn();
        long tagId = objectMapper.readTree(tagRes.getResponse().getContentAsString())
                .path("data").path("id").asLong();
        assertNull(redis.opsForValue().get(TagService.ALL_TAGS_CACHE_KEY));

        // 再次查询重新回填，删除自定义标签后再次失效
        tagService.list(null);
        assertNotNull(redis.opsForValue().get(TagService.ALL_TAGS_CACHE_KEY));
        mockMvc.perform(delete("/api/admin/tags/" + tagId)
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        assertNull(redis.opsForValue().get(TagService.ALL_TAGS_CACHE_KEY));

        // 管理后台概览缓存
        mockMvc.perform(get("/api/admin/overview")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk());
        assertNotNull(redis.opsForValue().get(AdminQueryService.OVERVIEW_CACHE_KEY));
    }
}
