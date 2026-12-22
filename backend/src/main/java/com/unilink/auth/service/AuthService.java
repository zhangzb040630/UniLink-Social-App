package com.unilink.auth.service;

import com.unilink.auth.dto.AuthResponse;
import com.unilink.auth.dto.LoginRequest;
import com.unilink.auth.dto.RegisterRequest;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.security.AuthUser;
import com.unilink.security.SessionService;
import com.unilink.user.entity.User;
import com.unilink.user.service.UserService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.TimeUnit;

@Service
public class AuthService {

    private static final int MAX_LOGIN_FAILURES = 5;
    private static final Duration LOCK_DURATION = Duration.ofMinutes(10);
    private static final DefaultRedisScript<Long> INCR_WITH_TTL = new DefaultRedisScript<>(
            "local c = redis.call('INCR', KEYS[1]) if c == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end return c",
            Long.class);

    private final PasswordEncoder passwordEncoder;
    private final SessionService sessionService;
    private final UserService userService;
    private final StringRedisTemplate redis;
    private final String dummyHash;

    public AuthService(PasswordEncoder passwordEncoder, SessionService sessionService,
                       UserService userService, StringRedisTemplate redis) {
        this.passwordEncoder = passwordEncoder;
        this.sessionService = sessionService;
        this.userService = userService;
        this.redis = redis;
        this.dummyHash = passwordEncoder.encode("dummy-password");
    }

    @Transactional
    public AuthResponse register(RegisterRequest req) {
        if (req.password().getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "密码过长");
        }
        String email = normalizeEmail(req.email());
        if (userService.existsUsername(req.username())) {
            throw new BusinessException(ErrorCode.USERNAME_TAKEN);
        }
        if (userService.existsPhone(req.phone())) {
            throw new BusinessException(ErrorCode.PHONE_TAKEN);
        }
        if (email != null && userService.existsEmail(email)) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }

        User user;
        try {
            user = userService.createAccount(req.username(), passwordEncoder.encode(req.password()),
                    req.phone(), email);
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.CONFLICT, "用户名、手机号或邮箱已被使用");
        }
        SessionService.IssuedToken issued = sessionService.create(user.getId(), user.getRole());
        return new AuthResponse(issued.token(), userService.buildMe(user));
    }

    public AuthResponse login(LoginRequest req) {
        String username = req.username().strip();
        String failKey = "login:fail:" + username.toLowerCase(Locale.ROOT);
        String failVal = redis.opsForValue().get(failKey);
        long failures = failVal == null ? 0 : Long.parseLong(failVal);
        if (failures >= MAX_LOGIN_FAILURES) {
            Long ttl = redis.getExpire(failKey, TimeUnit.SECONDS);
            long minutes = (ttl == null || ttl < 0) ? 10 : Math.max(1, (ttl + 59) / 60);
            throw new BusinessException(ErrorCode.ACCOUNT_LOCKED, "登录失败次数过多，请 " + minutes + " 分钟后再试");
        }
        User user = userService.findByUsername(username);
        boolean passwordOk;
        if (user == null) {
            passwordEncoder.matches(req.password(), dummyHash);
            passwordOk = false;
        } else {
            passwordOk = passwordEncoder.matches(req.password(), user.getPasswordHash());
        }
        if (!passwordOk) {
            redis.execute(INCR_WITH_TTL, List.of(failKey), String.valueOf(LOCK_DURATION.toSeconds()));
            throw new BusinessException(ErrorCode.BAD_CREDENTIALS);
        }
        if ("BANNED".equals(user.getStatus())) {
            throw new BusinessException(ErrorCode.ACCOUNT_BANNED);
        }
        redis.delete(failKey);
        userService.updateLastActiveAt(user.getId());
        SessionService.IssuedToken issued = sessionService.create(user.getId(), user.getRole());
        return new AuthResponse(issued.token(), userService.buildMe(user));
    }

    public void logout(AuthUser me) {
        sessionService.revoke(me.sid());
    }

    private String normalizeEmail(String email) {
        if (email == null || email.isBlank()) {
            return null;
        }
        return email.strip().toLowerCase(Locale.ROOT);
    }
}
