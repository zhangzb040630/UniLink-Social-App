package com.unilink.post.dto;

import java.time.LocalDateTime;
import java.util.List;

public record AdminPostItem(
        Long id,
        Long authorId,
        String authorUsername,
        String authorNickname,
        String authorAvatarUrl,
        String authorStatus,
        String content,
        List<String> imageUrls,
        String visibility,
        int likeCount,
        int commentCount,
        int favoriteCount,
        boolean deleted,
        LocalDateTime expiresAt,
        LocalDateTime createdAt
) {
}
