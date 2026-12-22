package com.unilink.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtServiceTest {

    private final JwtService jwt = new JwtService("unit-test-secret-key-0123456789-0123456789", 1);

    @Test
    void generates_and_parses_claims() {
        String token = jwt.generate(7L, "USER", "sid-1");
        Claims claims = jwt.parse(token);
        assertThat(claims.getSubject()).isEqualTo("7");
        assertThat(claims.get("role", String.class)).isEqualTo("USER");
        assertThat(claims.get("sid", String.class)).isEqualTo("sid-1");
    }

    @Test
    void rejects_tampered_token() {
        String token = jwt.generate(7L, "USER", "sid-1") + "x";
        assertThatThrownBy(() -> jwt.parse(token)).isInstanceOf(JwtException.class);
    }
}
