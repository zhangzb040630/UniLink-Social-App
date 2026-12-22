package com.unilink.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.common.api.ApiResponse;
import com.unilink.common.error.ErrorCode;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;
import java.util.Set;

public class OnboardingGateFilter extends OncePerRequestFilter {

    private static final List<String> ALLOW_PREFIXES = List.of(
            "/api/auth/", "/api/files/", "/uploads/");
    private static final Set<String> ALLOW_EXACT = Set.of(
            "/api/tags",
            "/api/tags/custom",
            "/api/users/me",
            "/api/users/me/profile",
            "/api/users/me/onboarding",
            "/api/users/me/tags",
            "/api/users/me/email",
            "/api/users/me/password",
            "/api/users/me/avatar");

    private final UserMapper userMapper;
    private final ObjectMapper objectMapper;

    public OnboardingGateFilter(UserMapper userMapper, ObjectMapper objectMapper) {
        this.userMapper = userMapper;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.getPrincipal() instanceof AuthUser me && !isAllowed(request.getRequestURI())) {
            User user = userMapper.selectById(me.id());
            if (user != null && !Boolean.TRUE.equals(user.getOnboardingDone())) {
                response.setStatus(ErrorCode.ONBOARDING_REQUIRED.getHttpStatus().value());
                response.setContentType("application/json;charset=UTF-8");
                response.getWriter().write(objectMapper.writeValueAsString(ApiResponse.error(
                        ErrorCode.ONBOARDING_REQUIRED.getCode(), ErrorCode.ONBOARDING_REQUIRED.getMessage())));
                return;
            }
        }
        chain.doFilter(request, response);
    }

    private boolean isAllowed(String path) {
        if (ALLOW_EXACT.contains(path)) {
            return true;
        }
        for (String prefix : ALLOW_PREFIXES) {
            if (path.startsWith(prefix)) {
                return true;
            }
        }
        return false;
    }
}
