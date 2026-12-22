package com.unilink.user.dto;

import jakarta.validation.constraints.NotNull;

import java.util.List;

public record UpdateTagsRequest(
        @NotNull(message = "tagIds 不能为空") List<Long> tagIds,
        List<String> customTags
) {
}
