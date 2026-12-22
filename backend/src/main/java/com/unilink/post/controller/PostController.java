package com.unilink.post.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.post.dto.CreatePostRequest;
import com.unilink.post.dto.PostDetail;
import com.unilink.post.service.PostService;
import com.unilink.security.AuthUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/posts")
public class PostController {

    private final PostService postService;

    public PostController(PostService postService) {
        this.postService = postService;
    }

    @PostMapping
    public ApiResponse<PostDetail> create(@AuthenticationPrincipal AuthUser me,
                                          @RequestBody CreatePostRequest req) {
        return ApiResponse.ok(postService.create(me.id(), req));
    }

    @GetMapping("/{id}")
    public ApiResponse<PostDetail> detail(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id) {
        return ApiResponse.ok(postService.getDetail(me.id(), id));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AuthUser me,
                                    @PathVariable Long id) {
        postService.delete(me.id(), id);
        return ApiResponse.ok();
    }
}
