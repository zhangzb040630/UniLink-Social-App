package com.unilink.friend.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record BlockItemDto(UserCard user, LocalDateTime blockedAt) {
}
