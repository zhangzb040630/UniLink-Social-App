package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("user_tags")
public class UserTag {

    private Long userId;
    private Long tagId;
    private LocalDateTime createdAt;
}
