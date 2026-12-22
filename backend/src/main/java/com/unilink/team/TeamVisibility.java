package com.unilink.team;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum TeamVisibility {
    PUBLIC,
    PRIVATE;

    public static TeamVisibility parse(String raw) {
        if (raw == null || raw.isBlank()) {
            return PUBLIC;
        }
        try {
            return TeamVisibility.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "队伍可见性参数不合法");
        }
    }
}
