package com.unilink.friend.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record FriendRequestDto(
        Long id,
        UserCard user,
        Long fromUserId,
        Long toUserId,
        String message,
        String status,
        LocalDateTime createdAt,
        LocalDateTime handledAt
) {
}
