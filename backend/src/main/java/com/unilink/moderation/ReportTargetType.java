package com.unilink.moderation;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum ReportTargetType {
    USER,
    POST,
    COMMENT,
    TEAM;

    public static ReportTargetType parse(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "举报目标类型不能为空");
        }
        try {
            return ReportTargetType.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的举报目标类型");
        }
    }
}
