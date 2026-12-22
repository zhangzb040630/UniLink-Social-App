package com.unilink.user;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class UserFlowIT extends AbstractIntegrationTest {

    private List<Long> presetTagIds(String token, int count) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/tags").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk()).andReturn();
        JsonNode tags = objectMapper.readTree(res.getResponse().getContentAsString()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode tag : tags) {
            if (tag.path("isPreset").asBoolean()) {
                ids.add(tag.path("id").asLong());
            }
            if (ids.size() == count) {
                break;
            }
        }
        return ids;
    }

    @Test
    void onboarding_requires_3_to_5_tags_and_unlocks_the_gate() throws Exception {
        String token = registerFresh();
        List<Long> two = presetTagIds(token, 2);
        String bad = objectMapper.writeValueAsString(Map.of(
                "tagIds", two, "customTags", List.of(), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(bad))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10008));

        mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));

        List<Long> three = presetTagIds(token, 3);
        String ok = objectMapper.writeValueAsString(Map.of(
                "tagIds", three, "customTags", List.of("羽毛球搭子"), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(ok))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.onboardingDone").value(true))
                .andExpect(jsonPath("$.data.profile.currentStatus").value("找搭子中"))
                .andExpect(jsonPath("$.data.profile.tags.length()").value(4));

        int status = mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andReturn().getResponse().getStatus();
        org.assertj.core.api.Assertions.assertThat(status).isNotEqualTo(403);
    }

    @Test
    void profile_update_and_sensitive_word_check() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        Map<String, Object> dirty = new HashMap<>();
        dirty.put("nickname", "裸聊大神");
        dirty.put("gender", "MALE");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(dirty)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40002));

        Map<String, Object> clean = new HashMap<>();
        clean.put("nickname", "小野");
        clean.put("gender", "FEMALE");
        clean.put("birthday", "2002-05-01");
        clean.put("school", "浙江大学");
        clean.put("majorOrJob", "学生");
        clean.put("city", "杭州");
        clean.put("bio", "喜欢摄影和羽毛球");
        clean.put("currentStatus", "找搭子中");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(clean)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.nickname").value("小野"))
                .andExpect(jsonPath("$.data.profile.city").value("杭州"));
    }

    @Test
    void custom_tag_creation_and_tag_count_limits() throws Exception {
        String token = registerFresh();
        mockMvc.perform(post("/api/tags/custom").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", "露营"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("露营"))
                .andExpect(jsonPath("$.data.isPreset").value(false));

        completeOnboarding(token);
        List<Long> three = presetTagIds(token, 3);
        String tooFew = objectMapper.writeValueAsString(Map.of(
                "tagIds", three.subList(0, 2), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(tooFew))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10008));
        String fifteen = objectMapper.writeValueAsString(Map.of(
                "tagIds", presetTagIds(token, 15), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(fifteen))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.tags.length()").value(15));
    }

    @Test
    void change_password_and_update_email() throws Exception {
        String username = uniqueUsername();
        String token = registerAndGetToken(username, "Passw0rd1", uniquePhone());
        completeOnboarding(token);

        mockMvc.perform(put("/api/users/me/password").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "oldPassword", "WrongOld1", "newPassword", "Newpass123"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10007));

        mockMvc.perform(put("/api/users/me/password").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "oldPassword", "Passw0rd1", "newPassword", "Newpass123"))))
                .andExpect(status().isOk());
        String loginBody = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Newpass123"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(loginBody))
                .andExpect(status().isOk());

        String email = "user" + System.nanoTime() % 1_000_000L + "@example.com";
        mockMvc.perform(put("/api/users/me/email").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("email", email))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.email").value(email));

        String token2 = registerFresh();
        completeOnboarding(token2);
        mockMvc.perform(put("/api/users/me/email").header("Authorization", "Bearer " + token2)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("email", email))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(10003));
    }

    @Test
    void profile_update_is_full_replacement() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        Map<String, Object> full = new HashMap<>();
        full.put("nickname", "小野");
        full.put("gender", "FEMALE");
        full.put("city", "杭州");
        full.put("bio", "喜欢摄影");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(full)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.gender").value("FEMALE"))
                .andExpect(jsonPath("$.data.profile.city").value("杭州"));

        Map<String, Object> minimal = new HashMap<>();
        minimal.put("nickname", "小野2");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(minimal)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.nickname").value("小野2"))
                .andExpect(jsonPath("$.data.profile.gender").value("UNKNOWN"))
                .andExpect(jsonPath("$.data.profile.city").isEmpty());
    }

    @Test
    void update_tags_rejects_too_many_raw_items() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);
        Long first = presetTagIds(token, 1).get(0);
        String body = objectMapper.writeValueAsString(Map.of(
                "tagIds", Collections.nCopies(31, first), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10008));
    }

    @Test
    void update_tags_rejects_missing_tag() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);
        List<Long> three = presetTagIds(token, 3);
        String body = objectMapper.writeValueAsString(Map.of(
                "tagIds", List.of(999999L, three.get(1), three.get(2)), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void change_password_rejects_same_password() throws Exception {
        String token = registerFresh();
        mockMvc.perform(put("/api/users/me/password").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "oldPassword", "Passw0rd1", "newPassword", "Passw0rd1"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void onboarding_cannot_be_resubmitted() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);
        List<Long> three = presetTagIds(token, 3);
        String body = objectMapper.writeValueAsString(Map.of(
                "tagIds", three, "customTags", List.of(), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void update_email_rejects_too_long_email() throws Exception {
        String token = registerFresh();
        String longEmail = "a".repeat(96) + "@example.com";
        mockMvc.perform(put("/api/users/me/email").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("email", longEmail))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40001));
    }
}
