package com.unilink.security;

public record AuthUser(Long id, String role, String sid) {

    public boolean isAdmin() {
        return "ADMIN".equals(role);
    }
}
