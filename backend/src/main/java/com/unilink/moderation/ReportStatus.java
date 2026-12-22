package com.unilink.moderation;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum ReportStatus {
    PENDING,
    HANDLED,
    DISMISSED;

    public static ReportStatus parse(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "举报状态不能为空");
        }
        try {
            return ReportStatus.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的举报状态");
        }
    }
}
