package com.unilink.security;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.MvcResult;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class OnboardingGateIT extends AbstractIntegrationTest {

    @Autowired
    private UserMapper userMapper;

    @Test
    void new_user_is_blocked_from_non_allowlisted_endpoints() throws Exception {
        String token = registerFresh();
        mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));
    }

    @Test
    void new_user_can_still_access_allowlisted_endpoints() throws Exception {
        String token = registerFresh();
        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/tags/1/users").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));
    }

    @Test
    void onboarded_user_passes_the_gate() throws Exception {
        String username = uniqueUsername();
        String token = registerAndGetToken(username, "Passw0rd1", uniquePhone());
        User user = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, username));
        User patch = new User();
        patch.setId(user.getId());
        patch.setOnboardingDone(true);
        userMapper.updateById(patch);

        MvcResult res = mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andReturn();
        assertThat(res.getResponse().getStatus()).isNotEqualTo(403);
        assertThat(objectMapper.readTree(res.getResponse().getContentAsString()).path("code").asInt())
                .isNotEqualTo(40301);
    }
}
