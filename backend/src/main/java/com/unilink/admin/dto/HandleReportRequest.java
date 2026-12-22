package com.unilink.admin.dto;

import jakarta.validation.constraints.NotBlank;

public record HandleReportRequest(
        @NotBlank(message = "处理动作不能为空")
        String action
) {
}
