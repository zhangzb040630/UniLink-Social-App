package com.unilink.team.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record TeamMemberDto(UserCard user, String role, LocalDateTime joinedAt) {
}
