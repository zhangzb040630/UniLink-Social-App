package com.unilink.common.lock;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;

@Component
public class RedisLockHelper {

    private static final Logger log = LoggerFactory.getLogger(RedisLockHelper.class);

    private final RedissonClient redissonClient;

    public RedisLockHelper(RedissonClient redissonClient) {
        this.redissonClient = redissonClient;
    }

    /**
     * 使用 Redisson 固定租期非阻塞分布式锁（不自动续期）。
     */
    public <T> T executeWithLock(String key, Duration ttl, Supplier<T> action) {
        return doExecute(key, Duration.ZERO, ttl.toMillis(), action);
    }

    public void runWithLock(String key, Duration ttl, Runnable action) {
        executeWithLock(key, ttl, () -> {
            action.run();
            return null;
        });
    }

    /**
     * 使用 Redisson Watchdog 分布式锁（leaseTime = -1 自动续期，并在 waitTime 内等待重试）。
     */
    public <T> T executeWithWatchdogLock(String key, Duration waitTime, Supplier<T> action) {
        return doExecute(key, waitTime, -1L, action);
    }

    public void runWithWatchdogLock(String key, Duration waitTime, Runnable action) {
        executeWithWatchdogLock(key, waitTime, () -> {
            action.run();
            return null;
        });
    }

    private <T> T doExecute(String key, Duration waitTime, long leaseMillis, Supplier<T> action) {
        RLock lock = redissonClient.getLock(key);
        boolean acquired;
        try {
            long waitMillis = waitTime == null ? 0L : Math.max(0L, waitTime.toMillis());
            acquired = lock.tryLock(waitMillis, leaseMillis, TimeUnit.MILLISECONDS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            log.warn("等待分布式锁被中断 key={}", key);
            throw new BusinessException(ErrorCode.RATE_LIMITED, "当前操作人数较多，请稍后再试");
        } catch (Exception e) {
            log.error("获取分布式锁失败 key={}", key, e);
            throw new BusinessException(ErrorCode.INTERNAL_ERROR, "系统繁忙，请稍后再试");
        }
        if (!acquired) {
            throw new BusinessException(ErrorCode.RATE_LIMITED, "当前操作人数较多，请稍后再试");
        }
        try {
            return action.get();
        } finally {
            try {
                if (lock.isHeldByCurrentThread()) {
                    lock.unlock();
                }
            } catch (Exception e) {
                log.warn("释放分布式锁失败 key={}: {}", key, e.getMessage());
            }
        }
    }
}
