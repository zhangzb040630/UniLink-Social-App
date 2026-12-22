package com.unilink.moderation;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;

import java.util.Locale;

public enum ReportReason {
    SPAM,
    ADULT,
    ABUSE,
    FRAUD,
    OTHER;

    public static ReportReason parse(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "举报原因不能为空");
        }
        try {
            return ReportReason.valueOf(raw.strip().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的举报原因");
        }
    }
}
