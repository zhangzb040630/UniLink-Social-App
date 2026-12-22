package com.unilink.chat.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("conversation_members")
public class ConversationMember {

    private Long conversationId;
    private Long userId;
    private Long lastReadMessageId;
    private Long historyFromMessageId;
    private Integer strangerMsgCount;
    private LocalDateTime joinedAt;
}
