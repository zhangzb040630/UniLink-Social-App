package com.unilink.team.dto;

import java.time.LocalDateTime;

public record CreateTeamRequest(
        String title,
        String description,
        String coverUrl,
        LocalDateTime eventTime,
        String location,
        String visibility,
        String joinType,
        String joinQuestion,
        String password,
        Integer maxMembers
) {
}
