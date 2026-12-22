package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.security.crypto.password.PasswordEncoder;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;

class AdminInitializerIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;

    @Autowired
    UserProfileMapper userProfileMapper;

    @Autowired
    PasswordEncoder passwordEncoder;

    @Autowired
    AdminInitializer adminInitializer;

    @Test
    void seeds_an_admin_account() {
        User admin = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(admin).isNotNull();
        assertThat(admin.getUsername()).isEqualTo("admin");
        assertThat(admin.getOnboardingDone()).isTrue();
        assertThat(admin.getStatus()).isEqualTo("ACTIVE");
    }

    @Test
    void run_again_is_idempotent() {
        adminInitializer.run(new DefaultApplicationArguments());

        Long adminCount = userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(adminCount).isEqualTo(1L);
        User admin = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(admin).isNotNull();
        assertThat(admin.getUsername()).isEqualTo("admin");
    }

    @Test
    void plain_user_named_admin_does_not_crash_startup() {
        User seededAdmin = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(seededAdmin).isNotNull();
        userProfileMapper.deleteById(seededAdmin.getId());
        userMapper.deleteById(seededAdmin.getId());

        User plain = new User();
        plain.setUsername("admin");
        plain.setPasswordHash(passwordEncoder.encode("Passw0rd1"));
        plain.setPhone(uniquePhone());
        plain.setRole("USER");
        plain.setStatus("ACTIVE");
        plain.setOnboardingDone(false);
        userMapper.insert(plain);
        UserProfile plainProfile = new UserProfile();
        plainProfile.setUserId(plain.getId());
        plainProfile.setNickname("admin");
        plainProfile.setGender("UNKNOWN");
        userProfileMapper.insert(plainProfile);

        try {
            assertThatCode(() -> adminInitializer.run(new DefaultApplicationArguments()))
                    .doesNotThrowAnyException();

            Long adminCount = userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
            assertThat(adminCount).isZero();
            User reloaded = userMapper.selectById(plain.getId());
            assertThat(reloaded.getUsername()).isEqualTo("admin");
            assertThat(reloaded.getRole()).isEqualTo("USER");
        } finally {
            userProfileMapper.deleteById(plain.getId());
            userMapper.deleteById(plain.getId());
            adminInitializer.run(new DefaultApplicationArguments());
        }

        User reseeded = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(reseeded).isNotNull();
        assertThat(reseeded.getUsername()).isEqualTo("admin");
    }
}
