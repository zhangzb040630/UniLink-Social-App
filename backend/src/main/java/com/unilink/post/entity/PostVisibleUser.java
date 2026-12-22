package com.unilink.post.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("post_visible_users")
public class PostVisibleUser {

    private Long postId;
    private Long userId;
}
