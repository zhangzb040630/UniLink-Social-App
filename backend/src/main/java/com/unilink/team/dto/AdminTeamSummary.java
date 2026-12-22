package com.unilink.team.dto;

public record AdminTeamSummary(
        Long id,
        Long leaderId,
        String title,
        String status
) {
}
