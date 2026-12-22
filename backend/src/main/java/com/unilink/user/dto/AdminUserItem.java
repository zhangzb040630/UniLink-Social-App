package com.unilink.user.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;

public record AdminUserItem(
        Long id,
        String username,
        String nickname,
        String avatarUrl,
        String gender,
        LocalDate birthday,
        Integer age,
        String city,
        String phone,
        String email,
        String role,
        String status,
        boolean onboardingDone,
        LocalDateTime lastActiveAt,
        LocalDateTime createdAt
) {
}
