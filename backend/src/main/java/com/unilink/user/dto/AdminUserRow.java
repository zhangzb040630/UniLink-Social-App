package com.unilink.user.dto;

import lombok.Data;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
public class AdminUserRow {
    private Long id;
    private String username;
    private String nickname;
    private String avatarUrl;
    private String gender;
    private LocalDate birthday;
    private String city;
    private String phone;
    private String email;
    private String role;
    private String status;
    private Boolean onboardingDone;
    private LocalDateTime lastActiveAt;
    private LocalDateTime createdAt;
}
