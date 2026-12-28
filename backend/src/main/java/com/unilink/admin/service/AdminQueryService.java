package com.unilink.admin.service;

import com.unilink.admin.dto.AdminOverviewResponse;
import com.unilink.common.api.PageResult;
import com.unilink.moderation.dto.AdminReportItem;
import com.unilink.moderation.service.ReportService;
import com.unilink.post.dto.AdminPostItem;
import com.unilink.post.service.PostService;
import com.unilink.team.dto.AdminTeamItem;
import com.unilink.team.service.TeamQueryService;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.user.dto.AdminTagItem;
import com.unilink.user.dto.AdminUserItem;
import com.unilink.user.service.TagService;
import com.unilink.user.service.UserAdminService;
import com.unilink.user.service.UserService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;

@Service
public class AdminQueryService {

    private static final Logger log = LoggerFactory.getLogger(AdminQueryService.class);
    public static final String OVERVIEW_CACHE_KEY = "admin:overview";
    private static final Duration OVERVIEW_TTL = Duration.ofSeconds(30);

    private final UserService userService;
    private final UserAdminService userAdminService;
    private final TagService tagService;
    private final PostService postService;
    private final TeamQueryService teamQueryService;
    private final ReportService reportService;
    private final StringRedisTemplate redis;
    private final ObjectMapper objectMapper;

    public AdminQueryService(UserService userService,
                             UserAdminService userAdminService,
                             TagService tagService,
                             PostService postService,
                             TeamQueryService teamQueryService,
                             ReportService reportService,
                             StringRedisTemplate redis,
                             ObjectMapper objectMapper) {
        this.userService = userService;
        this.userAdminService = userAdminService;
        this.tagService = tagService;
        this.postService = postService;
        this.teamQueryService = teamQueryService;
        this.reportService = reportService;
        this.redis = redis;
        this.objectMapper = objectMapper;
    }

    public AdminOverviewResponse overview() {
        try {
            String raw = redis.opsForValue().get(OVERVIEW_CACHE_KEY);
            if (raw != null) {
                return objectMapper.readValue(raw, AdminOverviewResponse.class);
            }
        } catch (Exception e) {
            log.warn("读取管理后台概览缓存失败，降级查库: {}", e.getMessage());
        }
        AdminOverviewResponse fresh = new AdminOverviewResponse(
                userService.countNormalUsers(),
                postService.countActivePosts(),
                teamQueryService.countActiveTeams(),
                reportService.countPendingReports()
        );
        try {
            redis.opsForValue().set(OVERVIEW_CACHE_KEY, objectMapper.writeValueAsString(fresh), OVERVIEW_TTL);
        } catch (Exception e) {
            log.warn("写入管理后台概览缓存失败: {}", e.getMessage());
        }
        return fresh;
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
