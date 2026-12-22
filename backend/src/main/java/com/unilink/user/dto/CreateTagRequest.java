package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CreateTagRequest(
        @NotBlank(message = "标签名不能为空")
        @Size(min = 2, max = 10, message = "自定义标签需为 2-10 个字")
        String name
) {
}
