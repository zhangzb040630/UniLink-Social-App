package com.unilink.post.dto;

public record AdminPostSummary(
        Long id,
        Long authorId,
        String content,
        boolean deleted
) {
}
