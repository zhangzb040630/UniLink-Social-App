package com.unilink.security;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.UUID;

@Service
public class SessionService {

    private static final String SESSION_PREFIX = "session:";
    private static final String VERSION_PREFIX = "user:session-ver:";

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
        redis.opsForValue().set(SESSION_PREFIX + sid, userId + ":" + currentVersion(userId), ttl);
        return new IssuedToken(jwtService.generate(userId, role, sid), sid);
    }

    public boolean isValid(String sid, Long userId) {
        String value = redis.opsForValue().get(SESSION_PREFIX + sid);
        return value != null && value.equals(userId + ":" + currentVersion(userId));
    }

    public void revoke(String sid) {
        redis.delete(SESSION_PREFIX + sid);
    }

    public void revokeAll(Long userId) {
        redis.opsForValue().increment(VERSION_PREFIX + userId);
    }

    private String currentVersion(Long userId) {
        String v = redis.opsForValue().get(VERSION_PREFIX + userId);
        return v == null ? "0" : v;
    }
}
