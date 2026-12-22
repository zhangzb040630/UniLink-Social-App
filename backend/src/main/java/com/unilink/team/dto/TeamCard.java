package com.unilink.team.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record TeamCard(
        Long id,
        String title,
        String coverUrl,
        UserCard leader,
        int memberCount,
        Integer maxMembers,
        LocalDateTime eventTime,
        String location,
        String visibility,
        String joinType,
        boolean ended,
        int likeCount,
        int favoriteCount,
        boolean liked,
        boolean favorited,
        String myRole,
        LocalDateTime likedAt,
        LocalDateTime favoritedAt
) {
}
