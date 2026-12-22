package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class AdminInitializer implements ApplicationRunner {

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final PasswordEncoder passwordEncoder;

    @Value("${unilink.admin.username:admin}")
    private String adminUsername;

    @Value("${unilink.admin.password:Admin@123456}")
    private String adminPassword;

    public AdminInitializer(UserMapper userMapper, UserProfileMapper userProfileMapper,
                            PasswordEncoder passwordEncoder) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        Long count = userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        if (count != null && count > 0) {
            return;
        }
        User admin = new User();
        admin.setUsername(adminUsername);
        admin.setPasswordHash(passwordEncoder.encode(adminPassword));
        admin.setPhone("admin");
        admin.setRole("ADMIN");
        admin.setStatus("ACTIVE");
        admin.setOnboardingDone(true);
        userMapper.insert(admin);

        UserProfile profile = new UserProfile();
        profile.setUserId(admin.getId());
        profile.setNickname("管理员");
        profile.setGender("UNKNOWN");
        userProfileMapper.insert(profile);
    }
}
