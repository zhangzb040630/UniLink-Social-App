package com.unilink.chat.dto;

public record SendMessageRequest(String clientMsgId, String type, String content) {
}
