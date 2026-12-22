package com.unilink.chat.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("conversations")
public class Conversation {

    @TableId(type = IdType.AUTO)
    private Long id;
    private String type;
    private Long userAId;
    private Long userBId;
    private Long teamId;
    private LocalDateTime lastMessageAt;
    private LocalDateTime createdAt;
}
