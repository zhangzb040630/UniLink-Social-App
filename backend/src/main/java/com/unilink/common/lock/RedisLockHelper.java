package com.unilink.common.lock;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.util.List;
import java.util.UUID;
import java.util.function.Supplier;

@Component
public class RedisLockHelper {

    private static final Logger log = LoggerFactory.getLogger(RedisLockHelper.class);
    private static final DefaultRedisScript<Long> UNLOCK_SCRIPT = new DefaultRedisScript<>(
            "if redis.call('GET', KEYS[1]) == ARGV[1] then return redis.call('DEL', KEYS[1]) else return 0 end",
            Long.class);

    private final StringRedisTemplate redis;

    public RedisLockHelper(StringRedisTemplate redis) {
        this.redis = redis;
    }

    public <T> T executeWithLock(String key, Duration ttl, Supplier<T> action) {
        String token = UUID.randomUUID().toString();
        Boolean acquired;
        try {
            acquired = redis.opsForValue().setIfAbsent(key, token, ttl);
        } catch (Exception e) {
            log.error("获取分布式锁失败 key={}", key, e);
            throw new BusinessException(ErrorCode.INTERNAL_ERROR, "系统繁忙，请稍后再试");
        }
        if (!Boolean.TRUE.equals(acquired)) {
            throw new BusinessException(ErrorCode.RATE_LIMITED, "当前操作人数较多，请稍后再试");
        }
        try {
            return action.get();
        } finally {
            try {
                redis.execute(UNLOCK_SCRIPT, List.of(key), token);
            } catch (Exception e) {
                log.warn("释放分布式锁失败 key={}: {}", key, e.getMessage());
            }
        }
    }

    public void runWithLock(String key, Duration ttl, Runnable action) {
        executeWithLock(key, ttl, () -> {
            action.run();
            return null;
        });
    }
}
