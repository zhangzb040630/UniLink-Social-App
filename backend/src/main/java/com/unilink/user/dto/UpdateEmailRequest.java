package com.unilink.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UpdateEmailRequest(
        @NotBlank(message = "请填写邮箱")
        @Size(max = 100, message = "邮箱过长")
        @Email(message = "邮箱格式不正确")
        String email
) {
}
