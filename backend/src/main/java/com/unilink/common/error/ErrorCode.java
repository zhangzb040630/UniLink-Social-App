package com.unilink.common.error;

import org.springframework.http.HttpStatus;

public enum ErrorCode {
    OK(0, HttpStatus.OK, "ok"),
    BAD_REQUEST(40000, HttpStatus.BAD_REQUEST, "请求参数错误"),
    VALIDATION_FAILED(40001, HttpStatus.BAD_REQUEST, "参数校验失败"),
    SENSITIVE_WORD(40002, HttpStatus.BAD_REQUEST, "内容包含敏感词"),
    UNAUTHORIZED(40100, HttpStatus.UNAUTHORIZED, "未登录或登录已过期"),
    FORBIDDEN(40300, HttpStatus.FORBIDDEN, "没有权限"),
    ONBOARDING_REQUIRED(40301, HttpStatus.FORBIDDEN, "请先完成新手引导"),
    NOT_FOUND(40400, HttpStatus.NOT_FOUND, "资源不存在"),
    USER_NOT_FOUND(40401, HttpStatus.NOT_FOUND, "用户不存在或无法查看"),
    CONFLICT(40900, HttpStatus.CONFLICT, "操作冲突，请稍后再试"),
    RATE_LIMITED(42900, HttpStatus.TOO_MANY_REQUESTS, "操作过于频繁，请稍后再试"),
    METHOD_NOT_ALLOWED(40500, HttpStatus.METHOD_NOT_ALLOWED, "请求方法不支持"),
    INTERNAL_ERROR(50000, HttpStatus.INTERNAL_SERVER_ERROR, "服务器开小差了"),
    USERNAME_TAKEN(10001, HttpStatus.CONFLICT, "用户名已被占用"),
    PHONE_TAKEN(10002, HttpStatus.CONFLICT, "手机号已被注册"),
    EMAIL_TAKEN(10003, HttpStatus.CONFLICT, "邮箱已被使用"),
    BAD_CREDENTIALS(10004, HttpStatus.BAD_REQUEST, "用户名或密码错误"),
    ACCOUNT_LOCKED(10005, HttpStatus.TOO_MANY_REQUESTS, "登录失败次数过多，请稍后再试"),
    ACCOUNT_BANNED(10006, HttpStatus.FORBIDDEN, "账号已被封禁"),
    OLD_PASSWORD_WRONG(10007, HttpStatus.BAD_REQUEST, "旧密码不正确"),
    TAG_COUNT_INVALID(10008, HttpStatus.BAD_REQUEST, "标签数量需在 3~15 个之间"),
    POST_NOT_FOUND(40402, HttpStatus.NOT_FOUND, "动态不存在或已删除"),
    COMMENT_NOT_FOUND(40403, HttpStatus.NOT_FOUND, "评论不存在或已删除"),
    POST_INVISIBLE(30001, HttpStatus.NOT_FOUND, "动态不存在或无权查看"),
    NOT_POST_AUTHOR(30002, HttpStatus.FORBIDDEN, "无权操作该动态"),
    DAILY_LIMIT(30003, HttpStatus.TOO_MANY_REQUESTS, "今日操作次数已达上限，请明天再试");

    private final int code;
    private final HttpStatus httpStatus;
    private final String message;

    ErrorCode(int code, HttpStatus httpStatus, String message) {
        this.code = code;
        this.httpStatus = httpStatus;
        this.message = message;
    }

    public int getCode() {
        return code;
    }

    public HttpStatus getHttpStatus() {
        return httpStatus;
    }

    public String getMessage() {
        return message;
    }
}
