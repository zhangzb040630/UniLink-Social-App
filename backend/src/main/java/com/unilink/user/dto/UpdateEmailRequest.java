package com.unilink.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record UpdateEmailRequest(
        @NotBlank(message = "请填写邮箱")
        @Email(message = "邮箱格式不正确")
        String email
) {
}
