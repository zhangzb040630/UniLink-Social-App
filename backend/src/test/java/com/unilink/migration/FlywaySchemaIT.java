package com.unilink.migration;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class FlywaySchemaIT extends AbstractIntegrationTest {

    @Autowired
    JdbcTemplate jdbcTemplate;

    @Test
    void creates_all_23_tables() {
        List<String> tables = jdbcTemplate.queryForList(
                "SELECT table_name FROM information_schema.tables " +
                        "WHERE table_schema = DATABASE() AND table_name <> 'flyway_schema_history'",
                String.class);
        assertThat(tables).containsExactlyInAnyOrder(
                "users", "user_profiles", "tags", "user_tags",
                "friend_requests", "friendships", "blocks",
                "teams", "team_members", "team_join_requests", "team_likes", "team_favorites",
                "posts", "post_images", "post_visible_users", "post_likes", "post_favorites", "post_comments",
                "conversations", "conversation_members", "messages",
                "notifications", "reports");
    }

    @Test
    void seeds_28_preset_tags() {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM tags WHERE is_preset = 1", Integer.class);
        assertThat(count).isEqualTo(28);
    }
}
