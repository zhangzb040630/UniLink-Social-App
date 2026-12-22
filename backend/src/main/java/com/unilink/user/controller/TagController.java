package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.CreateTagRequest;
import com.unilink.user.dto.TagDto;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.TagService;
import com.unilink.user.service.UserQueryService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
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
    private final UserQueryService userQueryService;

    public TagController(TagService tagService, UserQueryService userQueryService) {
        this.tagService = tagService;
        this.userQueryService = userQueryService;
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

    @GetMapping("/{id}/users")
    public ApiResponse<PageResult<UserCard>> usersByTag(@AuthenticationPrincipal AuthUser me,
                                                        @PathVariable Long id,
                                                        @RequestParam(required = false) Integer page,
                                                        @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(userQueryService.listUsersByTag(me.id(), id, page, pageSize));
    }
}
