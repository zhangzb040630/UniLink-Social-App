package com.unilink.recommend.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.recommend.dto.RecommendResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

import java.time.Duration;

@Component
public class RecommendCache {

    private static final Logger log = LoggerFactory.getLogger(RecommendCache.class);
    private static final String KEY_PREFIX = "rec:";
    private static final Duration CACHE_TTL = Duration.ofSeconds(300);

    private final StringRedisTemplate redis;
    private final ObjectMapper objectMapper;

    public RecommendCache(StringRedisTemplate redis, ObjectMapper objectMapper) {
        this.redis = redis;
        this.objectMapper = objectMapper;
    }

    public RecommendResponse get(Long viewerId) {
        if (viewerId == null) {
            return null;
        }
        String raw = redis.opsForValue().get(KEY_PREFIX + viewerId);
        if (raw == null) {
            return null;
        }
        try {
            return objectMapper.readValue(raw, RecommendResponse.class);
        } catch (Exception e) {
            log.warn("读取推荐缓存失败 viewerId={}: {}", viewerId, e.getMessage());
            return null;
        }
    }

    public void put(Long viewerId, RecommendResponse response) {
        if (viewerId == null || response == null) {
            return;
        }
        try {
            redis.opsForValue().set(KEY_PREFIX + viewerId, objectMapper.writeValueAsString(response), CACHE_TTL);
        } catch (Exception e) {
            log.warn("写入推荐缓存失败 viewerId={}: {}", viewerId, e.getMessage());
        }
    }

    public void evict(Long userId) {
        if (userId != null) {
            redis.delete(KEY_PREFIX + userId);
        }
    }

    public void evictBoth(Long u1, Long u2) {
        evict(u1);
        evict(u2);
    }
}
