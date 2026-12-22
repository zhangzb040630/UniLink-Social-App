package com.unilink.user.dto;

public record AdminUserBrief(
        Long id,
        String username,
        String nickname,
        String avatarUrl,
        String status
) {
}
