package com.unilink.admin.service;

import com.unilink.admin.dto.AdminOverviewResponse;
import com.unilink.common.api.PageResult;
import com.unilink.moderation.dto.AdminReportItem;
import com.unilink.moderation.service.ReportService;
import com.unilink.post.dto.AdminPostItem;
import com.unilink.post.service.PostService;
import com.unilink.team.dto.AdminTeamItem;
import com.unilink.team.service.TeamQueryService;
import com.unilink.user.dto.AdminTagItem;
import com.unilink.user.dto.AdminUserItem;
import com.unilink.user.service.TagService;
import com.unilink.user.service.UserAdminService;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;

@Service
public class AdminQueryService {

    private final UserService userService;
    private final UserAdminService userAdminService;
    private final TagService tagService;
    private final PostService postService;
    private final TeamQueryService teamQueryService;
    private final ReportService reportService;

    public AdminQueryService(UserService userService,
                             UserAdminService userAdminService,
                             TagService tagService,
                             PostService postService,
                             TeamQueryService teamQueryService,
                             ReportService reportService) {
        this.userService = userService;
        this.userAdminService = userAdminService;
        this.tagService = tagService;
        this.postService = postService;
        this.teamQueryService = teamQueryService;
        this.reportService = reportService;
    }

    public AdminOverviewResponse overview() {
        return new AdminOverviewResponse(
                userService.countNormalUsers(),
                postService.countActivePosts(),
                teamQueryService.countActiveTeams(),
                reportService.countPendingReports()
        );
    }

    public PageResult<AdminReportItem> listReports(String status, String targetType, Integer page, Integer pageSize) {
        return reportService.listReportsForAdmin(status, targetType, page, pageSize);
    }

    public PageResult<AdminUserItem> listUsers(String keyword, String status, Integer page, Integer pageSize) {
        return userAdminService.listUsersForAdmin(keyword, status, page, pageSize);
    }

    public PageResult<AdminPostItem> listPosts(String keyword, Boolean deleted, Integer page, Integer pageSize) {
        return postService.listPostsForAdmin(keyword, deleted, page, pageSize);
    }

    public PageResult<AdminTeamItem> listTeams(String keyword, String status, Integer page, Integer pageSize) {
        return teamQueryService.listTeamsForAdmin(keyword, status, page, pageSize);
    }

    public PageResult<AdminTagItem> listTags(Boolean onlyCustom, String keyword, Integer page, Integer pageSize) {
        return tagService.listTagsForAdmin(onlyCustom, keyword, page, pageSize);
    }
}
