package com.unilink.moderation.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record CreateReportRequest(
        @NotBlank(message = "举报目标类型不能为空")
        String targetType,
        @NotNull(message = "举报目标 ID 不能为空")
        @Positive(message = "举报目标 ID 不合法")
        Long targetId,
        @NotBlank(message = "举报原因不能为空")
        String reason,
        String description
) {
}
