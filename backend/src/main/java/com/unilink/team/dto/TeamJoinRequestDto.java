package com.unilink.team.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record TeamJoinRequestDto(
        Long id,
        Long teamId,
        UserCard applicant,
        String answer,
        String status,
        LocalDateTime createdAt,
        LocalDateTime handledAt
) {
}
