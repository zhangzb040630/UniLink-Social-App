package com.unilink.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record LoginRequest(
        @NotBlank(message = "用户名不能为空")
        @Size(max = 32, message = "用户名或密码格式不正确")
        String username,
        @NotBlank(message = "密码不能为空")
        @Size(max = 64, message = "用户名或密码格式不正确")
        String password
) {
}
