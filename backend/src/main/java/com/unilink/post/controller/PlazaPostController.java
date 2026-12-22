package com.unilink.post.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.post.dto.PostCard;
import com.unilink.post.service.PostService;
import com.unilink.security.AuthUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/plaza")
public class PlazaPostController {

    private final PostService postService;

    public PlazaPostController(PostService postService) {
        this.postService = postService;
    }

    @GetMapping("/posts")
    public ApiResponse<PageResult<PostCard>> feed(@AuthenticationPrincipal AuthUser me,
                                                  @RequestParam(required = false) Integer page,
                                                  @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(postService.listFeed(me.id(), page, pageSize));
    }
}
