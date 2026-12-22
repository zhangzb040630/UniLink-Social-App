package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

public record OnboardingRequest(
        @NotNull(message = "tagIds 不能为空") List<Long> tagIds,
        List<String> customTags,
        @NotBlank(message = "请填写当前状态")
        @Size(max = 50, message = "当前状态不能超过 50 个字")
        String currentStatus
) {
}
