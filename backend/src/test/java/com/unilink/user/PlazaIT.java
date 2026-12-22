package com.unilink.user;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.friend.entity.Block;
import com.unilink.friend.entity.FriendRequest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.BlockMapper;
import com.unilink.friend.mapper.FriendRequestMapper;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.post.entity.Post;
import com.unilink.post.mapper.PostMapper;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.time.LocalDate;
import java.time.LocalDateTime;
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

class PlazaIT extends AbstractIntegrationTest {

    @Autowired
    private FriendshipMapper friendshipMapper;

    @Autowired
    private FriendRequestMapper friendRequestMapper;

    @Autowired
    private BlockMapper blockMapper;

    @Autowired
    private UserMapper userMapper;

    @Autowired
    private PostMapper postMapper;

    @Autowired
    private StringRedisTemplate redis;

    private long getUserId(String token) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/users/me")
                        .header("Authorization", "Bearer " + token))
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
        for (JsonNode tag : tags) {
            if (tag.path("isPreset").asBoolean()) {
                ids.add(tag.path("id").asLong());
            }
        }
        return ids;
    }

    private void onboardWithTags(String token, List<Long> tagIds) throws Exception {
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "tagIds", tagIds, "customTags", List.of(), "currentStatus", "广场测试中"))))
                .andExpect(status().isOk());
    }

    private void updateProfile(String token, String nickname, String gender, LocalDate birthday,
                               String city, String school, String majorOrJob) throws Exception {
        mockMvc.perform(put("/api/users/me/profile")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "nickname", nickname,
                                "gender", gender,
                                "birthday", birthday.toString(),
                                "city", city,
                                "school", school,
                                "majorOrJob", majorOrJob,
                                "bio", "你好",
                                "currentStatus", "在线中"))))
                .andExpect(status().isOk());
    }

    private Set<Long> fetchPlazaIds(String token, String query) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/plaza/profiles" + query)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode list = objectMapper.readTree(res.getResponse().getContentAsString()).path("data").path("list");
        Set<Long> ids = new HashSet<>();
        for (JsonNode node : list) {
            ids.add(node.path("id").asLong());
        }
        return ids;
    }

    @Test
    void plaza_filters_and_exclusions() throws Exception {
        String viewerToken = registerFresh();
        String aliceToken = registerFresh();
        String bobToken = registerFresh();
        String unboardedToken = registerFresh();
        String bannedToken = registerFresh();
        String blockedToken = registerFresh();

        List<Long> tags = getPresetTagIds(viewerToken);
        onboardWithTags(viewerToken, tags.subList(0, 3));
        onboardWithTags(aliceToken, List.of(tags.get(0), tags.get(1), tags.get(2), tags.get(3)));
        onboardWithTags(bobToken, List.of(tags.get(4), tags.get(5), tags.get(6)));
        onboardWithTags(bannedToken, tags.subList(0, 3));
        onboardWithTags(blockedToken, tags.subList(0, 3));

        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        updateProfile(aliceToken, "Alice", "FEMALE", today.minusYears(22), "杭州", "浙江大学", "计算机");
        updateProfile(bobToken, "Bob", "MALE", today.minusYears(30), "上海", "复旦大学", "摄影师");

        long viewerId = getUserId(viewerToken);
        long aliceId = getUserId(aliceToken);
        long bobId = getUserId(bobToken);
        long unboardedId = getUserId(unboardedToken);
        long bannedId = getUserId(bannedToken);
        long blockedId = getUserId(blockedToken);

        User banPatch = new User();
        banPatch.setId(bannedId);
        banPatch.setStatus("BANNED");
        userMapper.updateById(banPatch);

        Block block = new Block();
        block.setBlockerId(blockedId);
        block.setBlockedId(viewerId);
        block.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        blockMapper.insert(block);

        // 默认排除自己、未引导、封禁、拉黑（及 admin）
        Set<Long> all = fetchPlazaIds(viewerToken, "");
        assertTrue(all.contains(aliceId));
        assertTrue(all.contains(bobId));
        assertFalse(all.contains(viewerId));
        assertFalse(all.contains(unboardedId));
        assertFalse(all.contains(bannedId));
        assertFalse(all.contains(blockedId));

        // 广场卡片标签最多 3 个
        MvcResult alicePlaza = mockMvc.perform(get("/api/plaza/profiles?city=杭州")
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode aliceNode = objectMapper.readTree(alicePlaza.getResponse().getContentAsString())
                .path("data").path("list").get(0);
        assertEquals(3, aliceNode.path("tags").size());

        // 标签多选 = 命中任一
        Set<Long> byTags = fetchPlazaIds(viewerToken, "?tagIds=" + tags.get(0) + "&tagIds=" + tags.get(6));
        assertTrue(byTags.contains(aliceId));
        assertTrue(byTags.contains(bobId));

        // 性别 / 年龄 / 城市 / 关键字（按本用例创建的 alice/bob 断言，避免受其他测试存量用户影响）
        Set<Long> females = fetchPlazaIds(viewerToken, "?gender=FEMALE&pageSize=50");
        assertTrue(females.contains(aliceId));
        assertFalse(females.contains(bobId));
        Set<Long> young = fetchPlazaIds(viewerToken, "?ageMin=20&ageMax=25&pageSize=50");
        assertTrue(young.contains(aliceId));
        assertFalse(young.contains(bobId));
        Set<Long> older = fetchPlazaIds(viewerToken, "?ageMin=28&ageMax=32&pageSize=50");
        assertTrue(older.contains(bobId));
        assertFalse(older.contains(aliceId));
        Set<Long> shanghai = fetchPlazaIds(viewerToken, "?city=上海&pageSize=50");
        assertTrue(shanghai.contains(bobId));
        assertFalse(shanghai.contains(aliceId));
        Set<Long> zhejiang = fetchPlazaIds(viewerToken, "?keyword=浙江&pageSize=50");
        assertTrue(zhejiang.contains(aliceId));
        assertFalse(zhejiang.contains(bobId));
        Set<Long> photo = fetchPlazaIds(viewerToken, "?keyword=摄影师&pageSize=50");
        assertTrue(photo.contains(bobId));
        assertFalse(photo.contains(aliceId));

        // 非法参数 -> 400
        mockMvc.perform(get("/api/plaza/profiles?gender=INVALID")
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/plaza/profiles?ageMin=30&ageMax=20")
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isBadRequest());
    }

    @Test
    void user_home_relation_states_post_filtering_and_online_status() throws Exception {
        String viewerToken = registerFresh();
        String targetToken = registerFresh();
        List<Long> tags = getPresetTagIds(viewerToken);
        onboardWithTags(viewerToken, tags.subList(0, 3));
        onboardWithTags(targetToken, tags.subList(0, 4));
        long viewerId = getUserId(viewerToken);
        long targetId = getUserId(targetToken);

        // target 发 PUBLIC、FRIENDS、PRIVATE、EXPIRED
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "公开", "visibility", "PUBLIC"))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "仅好友", "visibility", "FRIENDS"))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("content", "私密", "visibility", "PRIVATE"))))
                .andExpect(status().isOk());
        MvcResult expRes = mockMvc.perform(post("/api/posts")
                        .header("Authorization", "Bearer " + targetToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "content", "过期", "visibility", "PUBLIC",
                                "expiresAt", LocalDateTime.now(ZoneOffset.UTC).plusHours(1).toString() + "Z"))))
                .andExpect(status().isOk())
                .andReturn();
        long expId = objectMapper.readTree(expRes.getResponse().getContentAsString()).path("data").path("id").asLong();
        Post expPatch = new Post();
        expPatch.setId(expId);
        expPatch.setExpiresAt(LocalDateTime.now(ZoneOffset.UTC).minusMinutes(1));
        postMapper.updateById(expPatch);

        // NONE 关系：全量 4 个标签，动态只见公开 1 条
        mockMvc.perform(get("/api/users/" + targetId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.relation").value("NONE"))
                .andExpect(jsonPath("$.data.profile.tags.length()").value(4))
                .andExpect(jsonPath("$.data.posts.total").value(1));

        // PENDING_OUT
        FriendRequest req = new FriendRequest();
        req.setFromUserId(viewerId);
        req.setToUserId(targetId);
        req.setStatus("PENDING");
        req.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        friendRequestMapper.insert(req);
        mockMvc.perform(get("/api/users/" + targetId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.relation").value("PENDING_OUT"));

        // PENDING_IN
        FriendRequest revPatch = new FriendRequest();
        revPatch.setId(req.getId());
        revPatch.setFromUserId(targetId);
        revPatch.setToUserId(viewerId);
        friendRequestMapper.updateById(revPatch);
        mockMvc.perform(get("/api/users/" + targetId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.relation").value("PENDING_IN"));

        // FRIEND：可见 PUBLIC + FRIENDS 共 2 条（仍不含 PRIVATE / EXPIRED）
        Friendship f = new Friendship();
        f.setUserAId(Math.min(viewerId, targetId));
        f.setUserBId(Math.max(viewerId, targetId));
        f.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        friendshipMapper.insert(f);
        mockMvc.perform(get("/api/users/" + targetId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.relation").value("FRIEND"))
                .andExpect(jsonPath("$.data.posts.total").value(2));

        // 批量在线状态
        redis.opsForValue().set("ws:online:" + targetId, "1");
        mockMvc.perform(get("/api/users/online?ids=" + viewerId + "," + targetId)
                        .header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data['" + viewerId + "']").value(false))
                .andExpect(jsonPath("$.data['" + targetId + "']").value(true));

        // 拉黑后主页 404 USER_NOT_FOUND (40401)
        Block block = new Block();
        block.setBlockerId(viewerId);
        block.setBlockedId(targetId);
        block.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        blockMapper.insert(block);
        mockMvc.perform(get("/api/users/" + targetId).header("Authorization", "Bearer " + viewerToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40401));
    }
}
