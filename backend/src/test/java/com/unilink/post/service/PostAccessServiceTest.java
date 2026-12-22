package com.unilink.post.service;

import com.unilink.post.entity.Post;
import org.junit.jupiter.api.Test;

import java.time.LocalDateTime;
import java.time.ZoneOffset;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PostAccessServiceTest {

    private static final Long AUTHOR = 1L;
    private static final Long VIEWER = 2L;
    private static final LocalDateTime NOW = LocalDateTime.of(2026, 12, 22, 12, 0, 0);

    private Post buildPost(String visibility, LocalDateTime expiresAt, boolean deleted) {
        Post post = new Post();
        post.setId(100L);
        post.setAuthorId(AUTHOR);
        post.setVisibility(visibility);
        post.setExpiresAt(expiresAt);
        post.setDeleted(deleted);
        return post;
    }

    @Test
    void deleted_post_is_invisible_even_to_author() {
        Post deleted = buildPost("PUBLIC", null, true);
        assertFalse(PostAccessService.canView(deleted, AUTHOR, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(deleted, VIEWER, true, true, true, false, NOW));
        assertFalse(PostAccessService.canView(null, VIEWER, true, true, true, false, NOW));
    }

    @Test
    void banned_author_post_is_invisible_to_everyone() {
        Post post = buildPost("PUBLIC", null, false);
        assertFalse(PostAccessService.canView(post, AUTHOR, false, false, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, false, true, true, false, NOW));
    }

    @Test
    void public_post_respects_expiration_and_blocks() {
        Post permanent = buildPost("PUBLIC", null, false);
        Post future = buildPost("PUBLIC", NOW.plusHours(1), false);
        Post expired = buildPost("PUBLIC", NOW.minusSeconds(1), false);
        Post exactExpiry = buildPost("PUBLIC", NOW, false);

        assertTrue(PostAccessService.canView(permanent, VIEWER, true, false, false, false, NOW));
        assertTrue(PostAccessService.canView(future, VIEWER, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(expired, VIEWER, true, true, true, false, NOW));
        assertFalse(PostAccessService.canView(exactExpiry, VIEWER, true, true, true, false, NOW));
        assertTrue(PostAccessService.canView(expired, AUTHOR, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(permanent, VIEWER, true, true, true, true, NOW));
    }

    @Test
    void friends_post_only_visible_to_current_friends_and_author() {
        Post post = buildPost("FRIENDS", null, false);
        assertTrue(PostAccessService.canView(post, AUTHOR, true, false, false, false, NOW));
        assertTrue(PostAccessService.canView(post, VIEWER, true, true, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, true, false, true, NOW));
    }

    @Test
    void partial_post_requires_both_allowlist_and_current_friendship() {
        Post post = buildPost("PARTIAL", null, false);
        assertTrue(PostAccessService.canView(post, AUTHOR, true, false, false, false, NOW));
        assertTrue(PostAccessService.canView(post, VIEWER, true, true, true, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, false, true, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, true, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, true, true, true, NOW));
    }

    @Test
    void private_post_only_visible_to_author() {
        Post post = buildPost("PRIVATE", null, false);
        assertTrue(PostAccessService.canView(post, AUTHOR, true, false, false, false, NOW));
        assertFalse(PostAccessService.canView(post, VIEWER, true, true, true, false, NOW));
    }

    @Test
    void five_arg_overload_uses_current_utc_time() {
        LocalDateTime future = LocalDateTime.now(ZoneOffset.UTC).plusMinutes(5);
        LocalDateTime past = LocalDateTime.now(ZoneOffset.UTC).minusMinutes(5);
        assertTrue(PostAccessService.canView(buildPost("PUBLIC", future, false), VIEWER, false, false, false));
        assertFalse(PostAccessService.canView(buildPost("PUBLIC", past, false), VIEWER, false, false, false));
    }
}
