package com.unilink.post.service;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

@Component
public class FeedCacheEvictor {

    public static final String GLOBAL_VERSION_KEY = "feed:posts:ver";
    public static final String USER_VERSION_PREFIX = "feed:posts:uver:";

    private final StringRedisTemplate redis;

    public FeedCacheEvictor(StringRedisTemplate redis) {
        this.redis = redis;
    }

    public void evictAll() {
        redis.opsForValue().increment(GLOBAL_VERSION_KEY);
    }

    public void evict(Long viewerId) {
        if (viewerId != null) {
            redis.opsForValue().increment(USER_VERSION_PREFIX + viewerId);
        }
    }

    public String page1CacheKey(Long viewerId) {
        String globalVer = redis.opsForValue().get(GLOBAL_VERSION_KEY);
        String userVer = redis.opsForValue().get(USER_VERSION_PREFIX + viewerId);
        return "feed:posts:p1:"
                + (globalVer == null ? "0" : globalVer)
                + ":"
                + (userVer == null ? "0" : userVer)
                + ":"
                + viewerId;
    }
}
