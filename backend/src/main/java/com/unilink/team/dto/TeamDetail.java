package com.unilink.team.dto;

import com.unilink.user.dto.UserCard;

import java.time.LocalDateTime;
import java.util.List;

public record TeamDetail(
        Long id,
        String title,
        String description,
        String coverUrl,
        UserCard leader,
        int memberCount,
        Integer maxMembers,
        LocalDateTime eventTime,
        String location,
        String visibility,
        String joinType,
        String joinQuestion,
        String announcement,
        boolean ended,
        boolean dissolved,
        int likeCount,
        int favoriteCount,
        boolean liked,
        boolean favorited,
        String myRole,
        Long myPendingRequestId,
        Integer pendingRequestCount,
        Long conversationId,
        List<TeamMemberDto> members,
        LocalDateTime createdAt
) {
}
