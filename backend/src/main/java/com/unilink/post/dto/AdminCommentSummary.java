package com.unilink.post.dto;

public record AdminCommentSummary(
        Long id,
        Long postId,
        Long authorId,
        String content,
        boolean deleted
) {
}
