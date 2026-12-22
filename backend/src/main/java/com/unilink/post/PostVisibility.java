package com.unilink.post;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum PostVisibility {
    PUBLIC,
    FRIENDS,
    PARTIAL,
    PRIVATE;

    public static PostVisibility parse(String raw) {
        if (raw == null || raw.isBlank()) {
            return PUBLIC;
        }
        try {
            return PostVisibility.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "可见性参数不合法");
        }
    }
}
