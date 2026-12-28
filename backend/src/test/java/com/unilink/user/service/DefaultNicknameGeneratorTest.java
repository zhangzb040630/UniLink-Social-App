package com.unilink.user.service;

import com.unilink.common.sensitive.SensitiveWordFilter;
import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.util.HashSet;
import java.util.Set;
import java.util.regex.Pattern;

import static org.assertj.core.api.Assertions.assertThat;

class DefaultNicknameGeneratorTest {

    private static final Pattern FORMAT = Pattern.compile("^[\\u4e00-\\u9fa5]{4}\\d{2}$");

    @Test
    void generates_friendly_random_nicknames_without_sensitive_words() throws IOException {
        SensitiveWordFilter filter = new SensitiveWordFilter();
        filter.load();

        Set<String> seen = new HashSet<>();
        for (int i = 0; i < 50; i++) {
            String nickname = DefaultNicknameGenerator.generate();
            assertThat(nickname).hasSize(6);
            assertThat(FORMAT.matcher(nickname).matches()).isTrue();
            filter.check(nickname);
            seen.add(nickname);
        }
        assertThat(seen.size()).isGreaterThan(10);
    }
}
