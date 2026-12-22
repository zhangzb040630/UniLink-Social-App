package com.unilink.common.sensitive;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import jakarta.annotation.PostConstruct;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

@Component
public class SensitiveWordFilter {

    private List<String> words = List.of();

    @PostConstruct
    public void load() throws IOException {
        List<String> loaded = new ArrayList<>();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(
                new ClassPathResource("sensitive-words.txt").getInputStream(), StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                String word = line.strip();
                if (!word.isEmpty() && !word.startsWith("#")) {
                    loaded.add(word);
                }
            }
        }
        this.words = List.copyOf(loaded);
    }

    public void check(String... texts) {
        for (String text : texts) {
            if (text == null) {
                continue;
            }
            for (String word : words) {
                if (text.contains(word)) {
                    throw new BusinessException(ErrorCode.SENSITIVE_WORD);
                }
            }
        }
    }
}
