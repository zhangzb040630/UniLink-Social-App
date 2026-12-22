package com.unilink.friend.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("blocks")
public class Block {

    private Long blockerId;
    private Long blockedId;
    private LocalDateTime createdAt;
}
