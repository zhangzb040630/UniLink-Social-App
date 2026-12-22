package com.unilink.recommend.dto;

import com.unilink.user.dto.UserCard;

public record RecommendItem(UserCard user, int score, String reason) {
}
