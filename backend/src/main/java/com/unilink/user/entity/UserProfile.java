package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
@TableName("user_profiles")
public class UserProfile {

    @TableId(type = IdType.INPUT)
    private Long userId;
    private String nickname;
    private String avatarUrl;
    private String coverUrl;
    private String gender;
    private LocalDate birthday;
    private String school;
    private String majorOrJob;
    private String city;
    private String bio;
    private String currentStatus;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
}
