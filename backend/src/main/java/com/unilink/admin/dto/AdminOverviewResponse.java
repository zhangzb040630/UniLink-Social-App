package com.unilink.admin.dto;

public record AdminOverviewResponse(
        long userCount,
        long postCount,
        long teamCount,
        long pendingReportCount
) {
}
