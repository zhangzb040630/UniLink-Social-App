package com.unilink.security;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class SessionServiceIT extends AbstractIntegrationTest {

    @Autowired
    private SessionService sessionService;

    @Test
    void create_issues_session_bound_to_the_user() {
        Long userA = 101L;
        Long userB = 102L;

        SessionService.IssuedToken issued = sessionService.create(userA, "USER");

        assertThat(issued.token()).isNotBlank();
        assertThat(issued.sid()).isNotBlank();
        assertThat(sessionService.isValid(issued.sid(), userA)).isTrue();
        assertThat(sessionService.isValid(issued.sid(), userB)).isFalse();
    }

    @Test
    void revoke_invalidates_only_the_given_session() {
        Long user = 201L;
        SessionService.IssuedToken first = sessionService.create(user, "USER");
        SessionService.IssuedToken second = sessionService.create(user, "USER");

        sessionService.revoke(first.sid());

        assertThat(sessionService.isValid(first.sid(), user)).isFalse();
        assertThat(sessionService.isValid(second.sid(), user)).isTrue();
    }

    @Test
    void revokeAll_invalidates_old_sessions_but_a_new_session_stays_valid() {
        Long user = 301L;
        SessionService.IssuedToken old1 = sessionService.create(user, "USER");
        SessionService.IssuedToken old2 = sessionService.create(user, "USER");

        sessionService.revokeAll(user);

        assertThat(sessionService.isValid(old1.sid(), user)).isFalse();
        assertThat(sessionService.isValid(old2.sid(), user)).isFalse();

        SessionService.IssuedToken fresh = sessionService.create(user, "USER");
        assertThat(sessionService.isValid(fresh.sid(), user)).isTrue();
        assertThat(sessionService.isValid(old1.sid(), user)).isFalse();
        assertThat(sessionService.isValid(old2.sid(), user)).isFalse();
    }

    @Test
    void sessions_of_different_users_are_independent() {
        Long userA = 401L;
        Long userB = 402L;
        SessionService.IssuedToken a = sessionService.create(userA, "USER");
        SessionService.IssuedToken b = sessionService.create(userB, "USER");

        sessionService.revokeAll(userA);

        assertThat(sessionService.isValid(a.sid(), userA)).isFalse();
        assertThat(sessionService.isValid(b.sid(), userB)).isTrue();
        assertThat(sessionService.isValid(b.sid(), userA)).isFalse();
        assertThat(sessionService.isValid(a.sid(), userB)).isFalse();
    }
}
