package com.unilink.common.error;

import com.unilink.common.api.ApiResponse;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.support.MissingServletRequestPartException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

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

    @Test
    void null_or_blank_message_falls_back_to_default() {
        ResponseEntity<ApiResponse<Void>> nullMessage = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, null));
        assertThat(nullMessage.getStatusCode().value()).isEqualTo(429);
        assertThat(nullMessage.getBody()).isNotNull();
        assertThat(nullMessage.getBody().message()).isEqualTo("登录失败次数过多，请稍后再试");

        ResponseEntity<ApiResponse<Void>> blankMessage = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, "   "));
        assertThat(blankMessage.getBody()).isNotNull();
        assertThat(blankMessage.getBody().message()).isEqualTo("登录失败次数过多，请稍后再试");
    }

    @Test
    void maps_missing_resource_to_404() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleNoResource(
                new NoResourceFoundException(HttpMethod.GET, "/api/nope"));
        assertThat(res.getStatusCode().value()).isEqualTo(404);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40400);
    }

    @Test
    void maps_method_not_supported_to_405() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleMethodNotAllowed(
                new HttpRequestMethodNotSupportedException("PUT"));
        assertThat(res.getStatusCode().value()).isEqualTo(405);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40500);
    }

    @Test
    void maps_upload_size_exceeded_to_400() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleUploadSize(
                new MaxUploadSizeExceededException(10 * 1024 * 1024));
        assertThat(res.getStatusCode().value()).isEqualTo(400);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40000);
        assertThat(res.getBody().message()).isEqualTo("图片不能超过 10MB");
    }

    @Test
    void maps_missing_multipart_part_to_400() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleMultipart(
                new MissingServletRequestPartException("file"));
        assertThat(res.getStatusCode().value()).isEqualTo(400);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40000);
    }
}
