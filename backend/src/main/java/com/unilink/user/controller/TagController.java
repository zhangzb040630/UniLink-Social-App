package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.CreateTagRequest;
import com.unilink.user.dto.TagDto;
import com.unilink.user.service.TagService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/tags")
public class TagController {

    private final TagService tagService;

    public TagController(TagService tagService) {
        this.tagService = tagService;
    }

    @GetMapping
    public ApiResponse<List<TagDto>> list(@RequestParam(required = false) String keyword) {
        return ApiResponse.ok(tagService.list(keyword));
    }

    @PostMapping("/custom")
    public ApiResponse<TagDto> createCustom(@AuthenticationPrincipal AuthUser me,
                                            @Valid @RequestBody CreateTagRequest req) {
        return ApiResponse.ok(tagService.createCustom(me.id(), req.name()));
    }
}
