package com.unilink.chat.dto;

import com.unilink.team.dto.TeamSummary;
import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;

public record ConversationItem(
        Long id,
        String type,
        UserCard peerUser,
        TeamSummary team,
        MessageDto lastMessage,
        long unread,
        Boolean isFriend,
        Integer strangerRemaining,
        boolean teamDissolved,
        LocalDateTime updatedAt
) {
}
