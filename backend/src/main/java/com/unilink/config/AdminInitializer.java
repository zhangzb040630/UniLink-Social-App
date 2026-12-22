package com.unilink.config;

import com.unilink.user.service.UserService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

@Component
public class AdminInitializer implements ApplicationRunner {

    private final UserService userService;

    @Value("${unilink.admin.username:admin}")
    private String adminUsername;

    @Value("${unilink.admin.password:Admin@123456}")
    private String adminPassword;

    public AdminInitializer(UserService userService) {
        this.userService = userService;
    }

    @Override
    public void run(ApplicationArguments args) {
        userService.seedAdminIfMissing(adminUsername, adminPassword);
    }
}
