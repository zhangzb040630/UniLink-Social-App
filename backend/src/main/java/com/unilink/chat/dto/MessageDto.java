package com.unilink.chat.dto;

import java.time.LocalDateTime;

public record MessageDto(
        Long id,
        Long conversationId,
        Long senderId,
        String type,
        String content,
        String clientMsgId,
        LocalDateTime createdAt
) {
}
