package com.unilink.common.sensitive;

import com.unilink.common.error.BusinessException;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class SensitiveWordFilterTest {

    @Test
    void detects_configured_word() throws Exception {
        SensitiveWordFilter filter = new SensitiveWordFilter();
        filter.load();
        assertThatThrownBy(() -> filter.check("正常内容", "这里有刷单信息"))
                .isInstanceOf(BusinessException.class)
                .hasMessage("内容包含敏感词");
    }

    @Test
    void passes_clean_text() throws Exception {
        SensitiveWordFilter filter = new SensitiveWordFilter();
        filter.load();
        assertThatCode(() -> filter.check("今天天气不错", null)).doesNotThrowAnyException();
    }
}
