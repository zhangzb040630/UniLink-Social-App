package com.unilink.user.dto;

import java.util.List;

public record ProfileSearchRequest(
        List<Long> tagIds,
        String gender,
        Integer ageMin,
        Integer ageMax,
        String city,
        String keyword,
        Integer page,
        Integer pageSize
) {
}
