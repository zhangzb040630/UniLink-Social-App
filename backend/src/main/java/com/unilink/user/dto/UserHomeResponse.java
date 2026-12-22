package com.unilink.user.dto;

import com.unilink.common.api.PageResult;
import com.unilink.post.dto.PostCard;

public record UserHomeResponse(
        UserCard profile,
        String relation,
        PageResult<PostCard> posts
) {
}
