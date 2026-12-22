package com.unilink.user.dto;

import java.time.LocalDateTime;

public record AdminTagItem(
        Long id,
        String name,
        String category,
        boolean isPreset,
        Long createdBy,
        String creatorNickname,
        long userCount,
        LocalDateTime createdAt
) {
}
