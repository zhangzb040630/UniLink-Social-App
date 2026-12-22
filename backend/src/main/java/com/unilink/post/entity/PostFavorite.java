package com.unilink.post.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("post_favorites")
public class PostFavorite {

    private Long postId;
    private Long userId;
    private LocalDateTime createdAt;
}
