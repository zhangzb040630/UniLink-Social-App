package com.unilink.moderation;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum ReportHandleAction {
    DISMISS,
    DELETE_CONTENT,
    BAN_USER,
    DISSOLVE_TEAM;

    public static ReportHandleAction parse(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "处理动作不能为空");
        }
        try {
            return ReportHandleAction.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的处理动作");
        }
    }
}
