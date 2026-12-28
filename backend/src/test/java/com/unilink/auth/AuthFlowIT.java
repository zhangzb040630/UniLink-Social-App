package com.unilink.auth;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AuthFlowIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;

    @Test
    void register_returns_token_and_me() throws Exception {
        String username = uniqueUsername();
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Passw0rd1", "phone", uniquePhone()));
        MvcResult res = mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(0))
                .andExpect(jsonPath("$.data.token").isNotEmpty())
                .andExpect(jsonPath("$.data.user.username").value(username))
                .andExpect(jsonPath("$.data.user.onboardingDone").value(false))
                .andReturn();
        String nickname = objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("user").path("profile").path("nickname").asText();
        org.junit.jupiter.api.Assertions.assertFalse(nickname.isBlank(), "默认昵称不能为空");
        org.junit.jupiter.api.Assertions.assertNotEquals(username, nickname, "默认昵称不应等于登录账号");
        org.junit.jupiter.api.Assertions.assertTrue(nickname.length() >= 2 && nickname.length() <= 20,
                "默认昵称长度应在 2-20 之间，实际=" + nickname);
    }

    @Test
    void register_duplicate_username_returns_409_10001() throws Exception {
        String username = uniqueUsername();
        registerAndGetToken(username, "Passw0rd1", uniquePhone());
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Passw0rd1", "phone", uniquePhone()));
        mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(10001))
                .andExpect(jsonPath("$.message").value("账号已存在"));
    }

    @Test
    void register_generates_random_nickname_and_updating_nickname_keeps_login_account() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        String token = registerAndGetToken(username, "Passw0rd1", phone);
        completeOnboarding(token);

        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put("/api/users/me/profile")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "nickname", "自定义新昵称",
                                "gender", "UNKNOWN"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value(username))
                .andExpect(jsonPath("$.data.profile.nickname").value("自定义新昵称"));

        // 原账号 + 密码仍可正常登录，并返回新昵称与原账号
        String loginBody = objectMapper.writeValueAsString(Map.of("username", username, "password", "Passw0rd1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(loginBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.user.username").value(username))
                .andExpect(jsonPath("$.data.user.profile.nickname").value("自定义新昵称"));
    }

    @Test
    void register_weak_password_returns_400_40001() throws Exception {
        String body = objectMapper.writeValueAsString(Map.of(
                "username", uniqueUsername(), "password", "12345678", "phone", uniquePhone()));
        mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40001));
    }

    @Test
    void login_then_me_and_users_me() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        String loginBody = objectMapper.writeValueAsString(Map.of("username", username, "password", "Passw0rd1"));
        MvcResult res = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON).content(loginBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.token").isNotEmpty())
                .andReturn();
        JsonNode node = objectMapper.readTree(res.getResponse().getContentAsString());
        String token = node.path("data").path("token").asText();

        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value(username));
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value(username));
    }

    @Test
    void five_wrong_passwords_lock_login() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        String wrong = objectMapper.writeValueAsString(Map.of("username", username, "password", "WrongPass1"));
        for (int i = 0; i < 5; i++) {
            mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value(10004));
        }
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(10005));
    }

    @Test
    void lockout_is_case_insensitive_on_username() throws Exception {
        String username = "MixCase01";
        registerAndGetToken(username, "Passw0rd1", uniquePhone());
        String[] variants = {"mixcase01", "MIXCASE01", "MixCase01", "mIXcASE01", "MIXCASE01"};
        for (int i = 0; i < 5; i++) {
            String wrong = objectMapper.writeValueAsString(
                    Map.of("username", variants[i], "password", "WrongPass1"));
            mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value(10004));
        }
        String locked = objectMapper.writeValueAsString(
                Map.of("username", "mixcase01", "password", "Passw0rd1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(locked))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(10005));
    }

    @Test
    void login_lockout_normalizes_username_whitespace_and_case() throws Exception {
        String username = uniqueUsername();
        registerAndGetToken(username, "Passw0rd1", uniquePhone());
        String paddedWrong = objectMapper.writeValueAsString(
                Map.of("username", username + "  ", "password", "WrongPass1"));
        for (int i = 0; i < 5; i++) {
            mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(paddedWrong))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value(10004));
        }
        String wrong = objectMapper.writeValueAsString(Map.of("username", username, "password", "WrongPass1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(10005));
    }

    @Test
    void banned_user_cannot_login() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        User user = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, username));
        user.setStatus("BANNED");
        userMapper.updateById(user);
        String body = objectMapper.writeValueAsString(Map.of("username", username, "password", "Passw0rd1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(10006));
    }

    @Test
    void logout_invalidates_token() throws Exception {
        String token = registerFresh();
        mockMvc.perform(post("/api/auth/logout").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value(40100));
    }
}
