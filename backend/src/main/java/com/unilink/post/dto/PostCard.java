package com.unilink.post.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;
import java.util.List;

public record PostCard(
        Long id,
        UserCard author,
        String content,
        List<String> images,
        String visibility,
        LocalDateTime expiresAt,
        LocalDateTime createdAt,
        int likeCount,
        int favoriteCount,
        int commentCount,
        boolean liked,
        boolean favorited,
        boolean isAuthor,
        boolean expired,
        LocalDateTime likedAt,
        LocalDateTime favoritedAt
) {
}
