package com.unilink.post.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.post.dto.CommentDto;
import com.unilink.post.dto.CreateCommentRequest;
import com.unilink.post.dto.ReplyDto;
import com.unilink.post.service.PostCommentService;
import com.unilink.security.AuthUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/posts/{id}/comments")
public class PostCommentController {

    private final PostCommentService postCommentService;

    public PostCommentController(PostCommentService postCommentService) {
        this.postCommentService = postCommentService;
    }

    @GetMapping
    public ApiResponse<PageResult<CommentDto>> list(@AuthenticationPrincipal AuthUser me,
                                                    @PathVariable Long id,
                                                    @RequestParam(required = false) Integer page,
                                                    @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(postCommentService.listComments(me.id(), id, page, pageSize));
    }

    @GetMapping("/{rootId}/replies")
    public ApiResponse<PageResult<ReplyDto>> listReplies(@AuthenticationPrincipal AuthUser me,
                                                         @PathVariable Long id,
                                                         @PathVariable Long rootId,
                                                         @RequestParam(required = false) Integer page,
                                                         @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(postCommentService.listReplies(me.id(), id, rootId, page, pageSize));
    }

    @PostMapping
    public ApiResponse<CommentDto> create(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id,
                                          @RequestBody CreateCommentRequest req) {
        return ApiResponse.ok(postCommentService.create(me.id(), id, req));
    }

    @DeleteMapping("/{commentId}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AuthUser me,
                                    @PathVariable Long id,
                                    @PathVariable Long commentId) {
        postCommentService.delete(me.id(), id, commentId);
        return ApiResponse.ok();
    }
}
