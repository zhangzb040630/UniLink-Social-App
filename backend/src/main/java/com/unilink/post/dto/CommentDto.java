package com.unilink.post.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;
import java.util.List;

public record CommentDto(
        Long id,
        Long postId,
        Long rootId,
        UserCard author,
        Long replyToUserId,
        String replyToNickname,
        String content,
        LocalDateTime createdAt,
        boolean canDelete,
        int replyCount,
        List<ReplyDto> topReplies
) {
}
