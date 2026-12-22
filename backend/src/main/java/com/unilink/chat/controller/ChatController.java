package com.unilink.chat.controller;

import com.unilink.chat.dto.ConversationItem;
import com.unilink.chat.dto.MarkReadRequest;
import com.unilink.chat.dto.MessageDto;
import com.unilink.chat.dto.SendMessageRequest;
import com.unilink.chat.service.MessageService;
import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/chat")
public class ChatController {

    private final MessageService messageService;

    public ChatController(MessageService messageService) {
        this.messageService = messageService;
    }

    @GetMapping("/conversations")
    public ApiResponse<PageResult<ConversationItem>> conversations(@AuthenticationPrincipal AuthUser me,
                                                                   @RequestParam(required = false) Integer page,
                                                                   @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(messageService.listConversations(me.id(), page, pageSize));
    }

    @PostMapping("/private/{userId}")
    public ApiResponse<Map<String, Long>> openPrivate(@AuthenticationPrincipal AuthUser me,
                                                      @PathVariable Long userId) {
        Long convId = messageService.openPrivate(me.id(), userId);
        return ApiResponse.ok(Map.of("conversationId", convId));
    }

    @GetMapping("/conversations/{id}/messages")
    public ApiResponse<List<MessageDto>> messages(@AuthenticationPrincipal AuthUser me,
                                                  @PathVariable Long id,
                                                  @RequestParam(required = false) Long beforeId,
                                                  @RequestParam(required = false) Integer limit) {
        return ApiResponse.ok(messageService.listMessages(me.id(), id, beforeId, limit));
    }

    @PostMapping("/conversations/{id}/messages")
    public ApiResponse<MessageDto> send(@AuthenticationPrincipal AuthUser me,
                                        @PathVariable Long id,
                                        @RequestBody SendMessageRequest req) {
        return ApiResponse.ok(messageService.send(me.id(), id, req.clientMsgId(), req.type(), req.content()));
    }

    @PostMapping("/conversations/{id}/read")
    public ApiResponse<Void> markRead(@AuthenticationPrincipal AuthUser me,
                                      @PathVariable Long id,
                                      @RequestBody MarkReadRequest req) {
        messageService.markRead(me.id(), id, req.lastReadMessageId());
        return ApiResponse.ok();
    }
}
