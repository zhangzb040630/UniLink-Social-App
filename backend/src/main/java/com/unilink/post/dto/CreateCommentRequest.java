package com.unilink.post.dto;

public record CreateCommentRequest(String content, Long rootId, Long replyToUserId) {
}
