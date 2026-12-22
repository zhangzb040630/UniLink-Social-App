package com.unilink.post.dto;

import java.time.LocalDateTime;
import java.util.List;

public record CreatePostRequest(
        String content,
        List<String> imageUrls,
        String visibility,
        List<Long> visibleUserIds,
        LocalDateTime expiresAt
) {
}
