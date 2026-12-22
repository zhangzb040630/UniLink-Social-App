package com.unilink.common.error;

import com.unilink.common.api.ApiResponse;
import org.junit.jupiter.api.Test;
import org.springframework.http.ResponseEntity;

import static org.assertj.core.api.Assertions.assertThat;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @Test
    void maps_business_exception_to_status_and_code() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleBusiness(new BusinessException(ErrorCode.USERNAME_TAKEN));
        assertThat(res.getStatusCode().value()).isEqualTo(409);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(10001);
        assertThat(res.getBody().message()).isEqualTo("用户名已被占用");
    }

    @Test
    void custom_message_overrides_default() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, "登录失败次数过多，请 8 分钟后再试"));
        assertThat(res.getStatusCode().value()).isEqualTo(429);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().message()).isEqualTo("登录失败次数过多，请 8 分钟后再试");
    }
}
