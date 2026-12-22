package com.unilink.security;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.Set;
import java.util.UUID;

@Service
public class SessionService {

    private static final String SESSION_PREFIX = "session:";
    private static final String USER_SESSIONS_PREFIX = "user:sessions:";

    private final StringRedisTemplate redis;
    private final JwtService jwtService;

    public SessionService(StringRedisTemplate redis, JwtService jwtService) {
        this.redis = redis;
        this.jwtService = jwtService;
    }

    public record IssuedToken(String token, String sid) {
    }

    public IssuedToken create(Long userId, String role) {
        String sid = UUID.randomUUID().toString();
        Duration ttl = Duration.ofMillis(jwtService.getExpireMillis());
        redis.opsForValue().set(SESSION_PREFIX + sid, String.valueOf(userId), ttl);
        redis.opsForSet().add(USER_SESSIONS_PREFIX + userId, sid);
        redis.expire(USER_SESSIONS_PREFIX + userId, ttl);
        return new IssuedToken(jwtService.generate(userId, role, sid), sid);
    }

    public boolean isValid(String sid, Long userId) {
        String value = redis.opsForValue().get(SESSION_PREFIX + sid);
        return value != null && value.equals(String.valueOf(userId));
    }

    public void revoke(String sid) {
        String value = redis.opsForValue().get(SESSION_PREFIX + sid);
        redis.delete(SESSION_PREFIX + sid);
        if (value != null) {
            redis.opsForSet().remove(USER_SESSIONS_PREFIX + value, sid);
        }
    }

    public void revokeAll(Long userId) {
        Set<String> sids = redis.opsForSet().members(USER_SESSIONS_PREFIX + userId);
        if (sids != null) {
            for (String sid : sids) {
                redis.delete(SESSION_PREFIX + sid);
            }
        }
        redis.delete(USER_SESSIONS_PREFIX + userId);
    }
}
