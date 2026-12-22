package com.unilink.team.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("teams")
public class Team {

    @TableId(type = IdType.AUTO)
    private Long id;
    private Long leaderId;
    private String title;
    private String description;
    private String coverUrl;
    private LocalDateTime eventTime;
    private String location;
    private String visibility;
    private String joinType;
    private String joinQuestion;
    private String passwordHash;
    private Integer maxMembers;
    private String announcement;
    private String status;
    private Integer likeCount;
    private Integer favoriteCount;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
}
