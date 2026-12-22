package com.unilink.user.dto;

import lombok.Data;

import java.time.LocalDateTime;

@Data
public class AdminTagRow {
    private Long id;
    private String name;
    private String category;
    private Boolean isPreset;
    private Long createdBy;
    private String creatorNickname;
    private Long userCount;
    private LocalDateTime createdAt;
}
