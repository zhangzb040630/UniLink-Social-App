package com.unilink.post.dto;

import lombok.Data;

import java.time.LocalDateTime;

@Data
public class PostInteractionRow {
    private Long id;
    private Long authorId;
    private String content;
    private String visibility;
    private LocalDateTime expiresAt;
    private Integer likeCount;
    private Integer commentCount;
    private Integer favoriteCount;
    private Boolean deleted;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
    private LocalDateTime likedAt;
    private LocalDateTime favoritedAt;
}
