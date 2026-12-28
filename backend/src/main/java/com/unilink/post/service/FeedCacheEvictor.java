package com.unilink.post.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;

@Component
public class FeedCacheEvictor {

    private static final Logger log = LoggerFactory.getLogger(FeedCacheEvictor.class);

    public static final String GLOBAL_VERSION_KEY = "feed:posts:ver";
    public static final String USER_VERSION_PREFIX = "feed:posts:uver:";
    public static final String POST_STATS_PREFIX = "post:stats:";
    private static final Duration POST_STATS_TTL = Duration.ofSeconds(120);

    private static final String FIELD_LIKE = "like";
    private static final String FIELD_FAVORITE = "favorite";
    private static final String FIELD_COMMENT = "comment";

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

    public void updatePostLikeCount(Long postId, int count) {
        updatePostStat(postId, FIELD_LIKE, count);
    }

    public void updatePostFavoriteCount(Long postId, int count) {
        updatePostStat(postId, FIELD_FAVORITE, count);
    }

    public void updatePostCommentCount(Long postId, int count) {
        updatePostStat(postId, FIELD_COMMENT, count);
    }

    private void updatePostStat(Long postId, String field, int count) {
        if (postId == null) {
            return;
        }
        try {
            String key = POST_STATS_PREFIX + postId;
            redis.opsForHash().put(key, field, String.valueOf(Math.max(0, count)));
            redis.expire(key, POST_STATS_TTL);
        } catch (Exception e) {
            log.warn("更新动态实时计数缓存失败 postId={}, field={}: {}", postId, field, e.getMessage());
        }
    }

    @SuppressWarnings("unchecked")
    public Map<Long, PostStatsOverlay> loadPostStats(Collection<Long> postIds) {
        if (postIds == null || postIds.isEmpty()) {
            return Map.of();
        }
        List<Long> uniqueIds = new ArrayList<>();
        for (Long id : new LinkedHashSet<>(postIds)) {
            if (id != null) {
                uniqueIds.add(id);
            }
        }
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        try {
            List<Object> responses = redis.executePipelined((RedisCallback<Object>) connection -> {
                for (Long id : uniqueIds) {
                    byte[] key = (POST_STATS_PREFIX + id).getBytes(StandardCharsets.UTF_8);
                    connection.hashCommands().hGetAll(key);
                }
                return null;
            });
            Map<Long, PostStatsOverlay> result = new HashMap<>();
            if (responses == null) {
                return result;
            }
            for (int i = 0; i < uniqueIds.size() && i < responses.size(); i++) {
                Object raw = responses.get(i);
                if (raw instanceof Map<?, ?> map && !map.isEmpty()) {
                    Integer like = parseIntField(map.get(FIELD_LIKE));
                    Integer fav = parseIntField(map.get(FIELD_FAVORITE));
                    Integer comment = parseIntField(map.get(FIELD_COMMENT));
                    if (like != null || fav != null || comment != null) {
                        result.put(uniqueIds.get(i), new PostStatsOverlay(like, fav, comment));
                    }
                }
            }
            return result;
        } catch (Exception e) {
            log.warn("批量读取动态实时计数缓存失败: {}", e.getMessage());
            return Map.of();
        }
    }

    private static Integer parseIntField(Object value) {
        if (value == null) {
            return null;
        }
        try {
            if (value instanceof byte[] bytes) {
                return Integer.parseInt(new String(bytes, StandardCharsets.UTF_8));
            }
            return Integer.parseInt(String.valueOf(value));
        } catch (NumberFormatException ignored) {
            return null;
        }
    }

    public record PostStatsOverlay(Integer likeCount, Integer favoriteCount, Integer commentCount) {
    }
}
