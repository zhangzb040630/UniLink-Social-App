package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class AdminInitializer implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(AdminInitializer.class);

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
            User existing = userMapper.selectList(new LambdaQueryWrapper<User>()
                            .eq(User::getRole, "ADMIN")
                            .orderByAsc(User::getId))
                    .stream().findFirst().orElse(null);
            if (existing != null && !passwordEncoder.matches(adminPassword, existing.getPasswordHash())) {
                log.warn("已存在管理员账号，ADMIN_PASSWORD 与现有密码不一致时不会自动覆盖");
            }
            return;
        }

        Long usernameCount = userMapper.selectCount(
                new LambdaQueryWrapper<User>().eq(User::getUsername, adminUsername));
        if (usernameCount != null && usernameCount > 0) {
            log.warn("用户名 {} 已被普通用户占用，跳过管理员初始化", adminUsername);
            return;
        }

        try {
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
        } catch (DuplicateKeyException e) {
            log.warn("管理员账号初始化冲突（可能为并发启动），跳过: {}", e.getMessage());
        }
    }
}
