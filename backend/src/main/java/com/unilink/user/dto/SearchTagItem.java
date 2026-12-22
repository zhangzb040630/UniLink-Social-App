package com.unilink.user.dto;

import lombok.Data;

@Data
public class SearchTagItem {
    private Long id;
    private String name;
    private String category;
    private Boolean isPreset;
    private Long userCount;
}
