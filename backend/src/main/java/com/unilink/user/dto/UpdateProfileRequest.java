package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record UpdateProfileRequest(
        @NotBlank(message = "昵称不能为空")
        @Size(max = 20, message = "昵称不能超过 20 个字")
        String nickname,

        @Pattern(regexp = "MALE|FEMALE|UNKNOWN", message = "性别取值不合法")
        String gender,

        LocalDate birthday,

        @Size(max = 64, message = "学校名称过长")
        String school,

        @Size(max = 64, message = "专业/职业过长")
        String majorOrJob,

        @Size(max = 64, message = "城市名称过长")
        String city,

        @Size(max = 100, message = "个性签名不能超过 100 个字")
        String bio,

        @Size(max = 50, message = "当前状态不能超过 50 个字")
        String currentStatus
) {
}
