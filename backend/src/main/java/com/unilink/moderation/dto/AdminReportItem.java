package com.unilink.moderation.dto;

import com.unilink.user.dto.AdminUserBrief;

import java.time.LocalDateTime;

public record AdminReportItem(
        Long id,
        String targetType,
        Long targetId,
        String targetSummary,
        boolean targetClosed,
        AdminUserBrief targetAuthor,
        AdminUserBrief reporter,
        String reason,
        String description,
        String status,
        Long handlerId,
        String handleAction,
        LocalDateTime handledAt,
        LocalDateTime createdAt
) {
}
