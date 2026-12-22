package com.unilink.admin.controller;

import com.unilink.admin.dto.AdminOverviewResponse;
import com.unilink.admin.dto.HandleReportRequest;
import com.unilink.admin.service.AdminQueryService;
import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.moderation.dto.AdminReportItem;
import com.unilink.moderation.service.ModerationService;
import com.unilink.post.dto.AdminPostItem;
import com.unilink.post.service.PostService;
import com.unilink.security.AuthUser;
import com.unilink.team.dto.AdminTeamItem;
import com.unilink.team.service.TeamService;
import com.unilink.user.dto.AdminTagItem;
import com.unilink.user.dto.AdminUserItem;
import com.unilink.user.service.TagService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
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
@RequestMapping("/api/admin")
@Tag(name = "管理后台")
public class AdminController {

    private final AdminQueryService adminQueryService;
    private final ModerationService moderationService;
    private final PostService postService;
    private final TeamService teamService;
    private final TagService tagService;

    public AdminController(AdminQueryService adminQueryService,
                           ModerationService moderationService,
                           PostService postService,
                           TeamService teamService,
                           TagService tagService) {
        this.adminQueryService = adminQueryService;
        this.moderationService = moderationService;
        this.postService = postService;
        this.teamService = teamService;
        this.tagService = tagService;
    }

    @GetMapping("/overview")
    @Operation(summary = "后台总览统计")
    public ApiResponse<AdminOverviewResponse> overview() {
        return ApiResponse.ok(adminQueryService.overview());
    }

    @GetMapping("/reports")
    @Operation(summary = "举报列表")
    public ApiResponse<PageResult<AdminReportItem>> listReports(
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String targetType,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(adminQueryService.listReports(status, targetType, page, pageSize));
    }

    @PostMapping("/reports/{id}/handle")
    @Operation(summary = "处理举报")
    public ApiResponse<Void> handleReport(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id,
                                          @Valid @RequestBody HandleReportRequest req) {
        moderationService.handleReport(me.id(), id, req.action());
        return ApiResponse.ok();
    }

    @GetMapping("/users")
    @Operation(summary = "用户列表")
    public ApiResponse<PageResult<AdminUserItem>> listUsers(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(adminQueryService.listUsers(keyword, status, page, pageSize));
    }

    @PostMapping("/users/{id}/ban")
    @Operation(summary = "封禁用户")
    public ApiResponse<Void> banUser(@AuthenticationPrincipal AuthUser me,
                                     @PathVariable Long id) {
        moderationService.banUser(me.id(), id);
        return ApiResponse.ok();
    }

    @PostMapping("/users/{id}/unban")
    @Operation(summary = "解封用户")
    public ApiResponse<Void> unbanUser(@AuthenticationPrincipal AuthUser me,
                                       @PathVariable Long id) {
        moderationService.unbanUser(me.id(), id);
        return ApiResponse.ok();
    }

    @GetMapping("/posts")
    @Operation(summary = "动态列表（默认包含已下架）")
    public ApiResponse<PageResult<AdminPostItem>> listPosts(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Boolean deleted,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(adminQueryService.listPosts(keyword, deleted, page, pageSize));
    }

    @DeleteMapping("/posts/{id}")
    @Operation(summary = "下架动态")
    public ApiResponse<Void> deletePost(@PathVariable Long id) {
        postService.deleteByAdmin(id);
        return ApiResponse.ok();
    }

    @GetMapping("/teams")
    @Operation(summary = "队伍列表")
    public ApiResponse<PageResult<AdminTeamItem>> listTeams(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(adminQueryService.listTeams(keyword, status, page, pageSize));
    }

    @PostMapping("/teams/{id}/dissolve")
    @Operation(summary = "解散队伍")
    public ApiResponse<Void> dissolveTeam(@PathVariable Long id) {
        teamService.dissolveByAdmin(id);
        return ApiResponse.ok();
    }

    @GetMapping("/tags")
    @Operation(summary = "标签列表（默认仅自定义标签）")
    public ApiResponse<PageResult<AdminTagItem>> listTags(
            @RequestParam(required = false, defaultValue = "true") Boolean onlyCustom,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(adminQueryService.listTags(onlyCustom, keyword, page, pageSize));
    }

    @DeleteMapping("/tags/{id}")
    @Operation(summary = "删除自定义标签")
    public ApiResponse<Void> deleteTag(@PathVariable Long id) {
        tagService.deleteCustomTag(id);
        return ApiResponse.ok();
    }
}
