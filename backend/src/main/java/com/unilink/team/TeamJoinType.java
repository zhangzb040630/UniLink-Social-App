package com.unilink.team;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum TeamJoinType {
    OPEN,
    APPROVAL,
    PASSWORD;

    public static TeamJoinType parse(String raw) {
        if (raw == null || raw.isBlank()) {
            return OPEN;
        }
        try {
            return TeamJoinType.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "加入方式参数不合法");
        }
    }
}
