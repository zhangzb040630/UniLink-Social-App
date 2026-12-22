package com.unilink.common.ratelimit;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Component
public class RateLimiter {

    private static final DefaultRedisScript<Long> INCR_WITH_TTL = new DefaultRedisScript<>(
            "local c = redis.call('INCR', KEYS[1]) if c == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end return c",
            Long.class);

    private final StringRedisTemplate redis;

    public RateLimiter(StringRedisTemplate redis) {
        this.redis = redis;
    }

    public void checkFixedWindow(String key, long limit, Duration window, ErrorCode onExceed) {
        Long count = redis.execute(INCR_WITH_TTL, List.of(key), String.valueOf(Math.max(1L, window.toSeconds())));
        if (count != null && count > limit) {
            throw new BusinessException(onExceed);
        }
    }

    public void checkDailyUtc(String scope, Long userId, long limit, ErrorCode onExceed) {
        String date = LocalDate.now(ZoneOffset.UTC).format(DateTimeFormatter.BASIC_ISO_DATE);
        String key = "limit:" + scope + ":" + userId + ":" + date;
        checkFixedWindow(key, limit, Duration.ofHours(25), onExceed);
    }
}
