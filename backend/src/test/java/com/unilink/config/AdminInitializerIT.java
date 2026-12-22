package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class AdminInitializerIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;

    @Test
    void seeds_an_admin_account() {
        User admin = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(admin).isNotNull();
        assertThat(admin.getUsername()).isEqualTo("admin");
        assertThat(admin.getOnboardingDone()).isTrue();
        assertThat(admin.getStatus()).isEqualTo("ACTIVE");
    }
}
