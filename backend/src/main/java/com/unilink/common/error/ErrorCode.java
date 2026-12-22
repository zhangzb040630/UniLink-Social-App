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
    DAILY_LIMIT(30003, HttpStatus.TOO_MANY_REQUESTS, "今日操作次数已达上限，请明天再试"),
    TEAM_NOT_FOUND(40404, HttpStatus.NOT_FOUND, "队伍不存在或无法查看"),
    FRIEND_REQUEST_NOT_FOUND(40405, HttpStatus.NOT_FOUND, "好友申请不存在"),
    JOIN_REQUEST_NOT_FOUND(40406, HttpStatus.NOT_FOUND, "入队申请不存在"),
    ALREADY_FRIEND(20001, HttpStatus.CONFLICT, "你们已经是好友了"),
    REQUEST_PENDING(20002, HttpStatus.CONFLICT, "已发送过好友申请，请等待对方处理"),
    REVERSE_PENDING(20003, HttpStatus.CONFLICT, "对方已向你发送好友申请，请直接同意"),
    BLOCKED(20004, HttpStatus.FORBIDDEN, "由于拉黑关系，无法执行此操作"),
    FRIEND_LIMIT(20005, HttpStatus.BAD_REQUEST, "好友数量已达上限"),
    TEAM_FULL(41001, HttpStatus.CONFLICT, "队伍人数已满"),
    TEAM_ENDED(41002, HttpStatus.BAD_REQUEST, "活动已结束，暂不可加入"),
    TEAM_DISSOLVED(41003, HttpStatus.BAD_REQUEST, "队伍已解散"),
    ALREADY_MEMBER(41004, HttpStatus.CONFLICT, "你已经在队伍中"),
    JOIN_PENDING(41005, HttpStatus.CONFLICT, "你已提交入队申请，请等待队长审批"),
    WRONG_PASSWORD(41006, HttpStatus.BAD_REQUEST, "入队密码不正确"),
    LEADER_CANNOT_LEAVE(41007, HttpStatus.BAD_REQUEST, "队长不能直接退出队伍，如需退出请解散队伍"),
    NOT_LEADER(41008, HttpStatus.FORBIDDEN, "仅队长可执行此操作"),
    NOT_MEMBER(41009, HttpStatus.FORBIDDEN, "你不是该队伍成员"),
    MAX_MEMBERS_TOO_SMALL(41010, HttpStatus.BAD_REQUEST, "人数上限不能小于当前成员数"),
    PRIVATE_FORBIDDEN(41011, HttpStatus.FORBIDDEN, "该私密队伍仅队长及其好友可见"),
    CONVERSATION_NOT_FOUND(40407, HttpStatus.NOT_FOUND, "会话不存在"),
    NOTIFICATION_NOT_FOUND(40408, HttpStatus.NOT_FOUND, "通知不存在"),
    TAG_NOT_FOUND(40409, HttpStatus.NOT_FOUND, "标签不存在"),
    NOT_FRIEND_LIMIT(50001, HttpStatus.FORBIDDEN, "非好友最多发送 3 条消息，请先添加好友"),
    MSG_TOO_LONG(50002, HttpStatus.BAD_REQUEST, "消息长度超出限制"),
    STRANGER_NO_IMAGE(50003, HttpStatus.FORBIDDEN, "成为好友后才能发送图片"),
    NOT_CONVERSATION_MEMBER(50004, HttpStatus.FORBIDDEN, "你不是该会话的成员"),
    TEAM_CHAT_READONLY(50005, HttpStatus.FORBIDDEN, "队伍已解散，群聊仅支持查看历史消息"),
    REPORT_NOT_FOUND(40410, HttpStatus.NOT_FOUND, "举报记录不存在"),
    ALREADY_REPORTED(60001, HttpStatus.CONFLICT, "你已举报过该内容"),
    REPORT_NOT_PENDING(60002, HttpStatus.CONFLICT, "该举报已被处理"),
    CANNOT_BAN_ADMIN(60003, HttpStatus.FORBIDDEN, "不能封禁管理员账号");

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
