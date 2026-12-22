package com.unilink.team.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("team_favorites")
public class TeamFavorite {

    private Long teamId;
    private Long userId;
    private LocalDateTime createdAt;
}
