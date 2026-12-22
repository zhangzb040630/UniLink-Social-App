package com.unilink.team.dto;

import java.time.LocalDateTime;

public record AdminTeamItem(
        Long id,
        String title,
        String description,
        String coverUrl,
        Long leaderId,
        String leaderUsername,
        String leaderNickname,
        String visibility,
        String joinType,
        int memberCount,
        Integer maxMembers,
        LocalDateTime eventTime,
        String location,
        String status,
        boolean ended,
        LocalDateTime createdAt
) {
}
