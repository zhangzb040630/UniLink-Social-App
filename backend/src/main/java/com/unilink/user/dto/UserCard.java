package com.unilink.user.dto;

import java.util.List;

public record UserCard(
        Long id,
        String nickname,
        String avatarUrl,
        String coverUrl,
        String gender,
        Integer age,
        String city,
        String school,
        String majorOrJob,
        String bio,
        String currentStatus,
        List<TagDto> tags,
        boolean online
) {
}
