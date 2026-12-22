package com.unilink.moderation.service;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.moderation.ReportHandleAction;
import com.unilink.moderation.ReportStatus;
import com.unilink.moderation.ReportTargetType;
import com.unilink.moderation.entity.Report;
import com.unilink.moderation.mapper.ReportMapper;
import com.unilink.post.dto.AdminCommentSummary;
import com.unilink.post.dto.AdminPostSummary;
import com.unilink.post.service.FeedCacheEvictor;
import com.unilink.post.service.PostCommentService;
import com.unilink.post.service.PostService;
import com.unilink.recommend.service.RecommendCache;
import com.unilink.security.SessionService;
import com.unilink.team.dto.AdminTeamSummary;
import com.unilink.team.service.TeamQueryService;
import com.unilink.team.service.TeamService;
import com.unilink.user.service.UserService;
import com.unilink.ws.WsSessionRegistry;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.EnumMap;
import java.util.EnumSet;
import java.util.Map;
import java.util.Set;

@Service
public class ModerationService {

    private static final Map<ReportTargetType, Set<ReportHandleAction>> ALLOWED_ACTIONS = buildAllowedActions();

    private final ReportMapper reportMapper;
    private final UserService userService;
    private final SessionService sessionService;
    private final WsSessionRegistry wsSessionRegistry;
    private final TeamService teamService;
    private final TeamQueryService teamQueryService;
    private final PostService postService;
    private final PostCommentService postCommentService;
    private final FeedCacheEvictor feedCacheEvictor;
    private final RecommendCache recommendCache;

    public ModerationService(ReportMapper reportMapper,
                             UserService userService,
                             SessionService sessionService,
                             WsSessionRegistry wsSessionRegistry,
                             TeamService teamService,
                             TeamQueryService teamQueryService,
                             PostService postService,
                             PostCommentService postCommentService,
                             FeedCacheEvictor feedCacheEvictor,
                             RecommendCache recommendCache) {
        this.reportMapper = reportMapper;
        this.userService = userService;
        this.sessionService = sessionService;
        this.wsSessionRegistry = wsSessionRegistry;
        this.teamService = teamService;
        this.teamQueryService = teamQueryService;
        this.postService = postService;
        this.postCommentService = postCommentService;
        this.feedCacheEvictor = feedCacheEvictor;
        this.recommendCache = recommendCache;
    }

    @Transactional
    public void banUser(Long adminId, Long userId) {
        userService.banUserStatus(userId);
        teamService.dissolveActiveTeamsByLeader(userId);
        sessionService.revokeAll(userId);
        wsSessionRegistry.disconnectUser(userId);
        feedCacheEvictor.evictAll();
        recommendCache.evict(userId);
    }

    @Transactional
    public void unbanUser(Long adminId, Long userId) {
        userService.unbanUserStatus(userId);
        feedCacheEvictor.evictAll();
        recommendCache.evict(userId);
    }

    @Transactional
    public void handleReport(Long adminId, Long reportId, String rawAction) {
        Report report = reportMapper.selectById(reportId);
        if (report == null) {
            throw new BusinessException(ErrorCode.REPORT_NOT_FOUND);
        }
        if (!ReportStatus.PENDING.name().equals(report.getStatus())) {
            throw new BusinessException(ErrorCode.REPORT_NOT_PENDING);
        }
        ReportTargetType targetType = ReportTargetType.parse(report.getTargetType());
        ReportHandleAction action = ReportHandleAction.parse(rawAction);
        if (!ALLOWED_ACTIONS.getOrDefault(targetType, Set.of()).contains(action)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "该举报目标不支持此处理动作");
        }

        String nextStatus = action == ReportHandleAction.DISMISS
                ? ReportStatus.DISMISSED.name()
                : ReportStatus.HANDLED.name();
        int updated = reportMapper.markHandledIfPending(reportId, nextStatus, adminId, action.name());
        if (updated == 0) {
            throw new BusinessException(ErrorCode.REPORT_NOT_PENDING);
        }

        Long targetId = report.getTargetId();
        switch (action) {
            case DISMISS -> {
                // 仅标记忽略，不对目标采取处置动作
            }
            case DELETE_CONTENT -> {
                switch (targetType) {
                    case POST -> postService.deleteByAdmin(targetId);
                    case COMMENT -> postCommentService.deleteByAdmin(targetId);
                    case USER -> banUser(adminId, targetId);
                    case TEAM -> teamService.dissolveByAdmin(targetId);
                }
            }
            case BAN_USER -> {
                Long targetUserId = resolveTargetOwnerId(targetType, targetId);
                banUser(adminId, targetUserId);
            }
            case DISSOLVE_TEAM -> teamService.dissolveByAdmin(targetId);
        }
    }

    private Long resolveTargetOwnerId(ReportTargetType targetType, Long targetId) {
        return switch (targetType) {
            case USER -> targetId;
            case POST -> {
                AdminPostSummary summary = postService.getAdminPostSummary(targetId);
                if (summary == null) {
                    throw new BusinessException(ErrorCode.POST_NOT_FOUND);
                }
                yield summary.authorId();
            }
            case COMMENT -> {
                AdminCommentSummary summary = postCommentService.getAdminCommentSummary(targetId);
                if (summary == null) {
                    throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
                }
                yield summary.authorId();
            }
            case TEAM -> {
                AdminTeamSummary summary = teamQueryService.getAdminTeamSummary(targetId);
                if (summary == null) {
                    throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
                }
                yield summary.leaderId();
            }
        };
    }

    private static Map<ReportTargetType, Set<ReportHandleAction>> buildAllowedActions() {
        Map<ReportTargetType, Set<ReportHandleAction>> map = new EnumMap<>(ReportTargetType.class);
        map.put(ReportTargetType.USER, EnumSet.of(
                ReportHandleAction.DISMISS, ReportHandleAction.BAN_USER, ReportHandleAction.DELETE_CONTENT));
        map.put(ReportTargetType.POST, EnumSet.of(
                ReportHandleAction.DISMISS, ReportHandleAction.DELETE_CONTENT, ReportHandleAction.BAN_USER));
        map.put(ReportTargetType.COMMENT, EnumSet.of(
                ReportHandleAction.DISMISS, ReportHandleAction.DELETE_CONTENT, ReportHandleAction.BAN_USER));
        map.put(ReportTargetType.TEAM, EnumSet.of(
                ReportHandleAction.DISMISS, ReportHandleAction.DISSOLVE_TEAM,
                ReportHandleAction.DELETE_CONTENT, ReportHandleAction.BAN_USER));
        return map;
    }
}
