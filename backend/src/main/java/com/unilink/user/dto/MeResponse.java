package com.unilink.user.dto;

import java.time.LocalDate;
import java.util.List;

public record MeResponse(
        Long id,
        String username,
        String phone,
        String email,
        String role,
        boolean onboardingDone,
        ProfileDto profile
) {
    public record ProfileDto(
            Long userId,
            String nickname,
            String avatarUrl,
            String coverUrl,
            String gender,
            LocalDate birthday,
            String school,
            String majorOrJob,
            String city,
            String bio,
            String currentStatus,
            List<TagDto> tags
    ) {
    }
}
