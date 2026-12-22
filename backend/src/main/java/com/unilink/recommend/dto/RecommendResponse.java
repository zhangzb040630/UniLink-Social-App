package com.unilink.recommend.dto;

import java.util.List;

public record RecommendResponse(List<RecommendItem> list, boolean needMoreTags, String hint) {
}
