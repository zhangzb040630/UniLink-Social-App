package com.unilink.notification.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record NotificationDto(
        Long id,
        String type,
        UserCard actor,
        String targetType,
        Long targetId,
        String content,
        boolean isRead,
        LocalDateTime createdAt
) {
}
