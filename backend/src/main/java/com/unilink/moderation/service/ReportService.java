package com.unilink.moderation.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.service.RelationService;
import com.unilink.moderation.ReportReason;
import com.unilink.moderation.ReportStatus;
import com.unilink.moderation.ReportTargetType;
import com.unilink.moderation.dto.AdminReportItem;
import com.unilink.moderation.dto.CreateReportRequest;
import com.unilink.moderation.dto.ReportSubmitResponse;
import com.unilink.moderation.entity.Report;
import com.unilink.moderation.mapper.ReportMapper;
import com.unilink.post.dto.AdminCommentSummary;
import com.unilink.post.dto.AdminPostSummary;
import com.unilink.post.service.PostAccessService;
import com.unilink.post.service.PostCommentService;
import com.unilink.post.service.PostService;
import com.unilink.team.TeamStatus;
import com.unilink.team.dto.AdminTeamSummary;
import com.unilink.team.service.TeamQueryService;
import com.unilink.user.dto.AdminUserBrief;
import com.unilink.user.service.UserAdminService;
import com.unilink.user.service.UserService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class ReportService {

    private static final int MAX_DESCRIPTION_LENGTH = 300;
    private static final int SUMMARY_MAX_LENGTH = 80;

    private final ReportMapper reportMapper;
    private final UserService userService;
    private final UserAdminService userAdminService;
    private final RelationService relationService;
    private final PostAccessService postAccessService;
    private final PostService postService;
    private final PostCommentService postCommentService;
    private final TeamQueryService teamQueryService;

    public ReportService(ReportMapper reportMapper,
                         UserService userService,
                         UserAdminService userAdminService,
                         RelationService relationService,
                         PostAccessService postAccessService,
                         PostService postService,
                         PostCommentService postCommentService,
                         TeamQueryService teamQueryService) {
        this.reportMapper = reportMapper;
        this.userService = userService;
        this.userAdminService = userAdminService;
        this.relationService = relationService;
        this.postAccessService = postAccessService;
        this.postService = postService;
        this.postCommentService = postCommentService;
        this.teamQueryService = teamQueryService;
    }

    @Transactional
    public ReportSubmitResponse submit(Long reporterId, CreateReportRequest req) {
        ReportTargetType targetType = ReportTargetType.parse(req.targetType());
        ReportReason reason = ReportReason.parse(req.reason());
        Long targetId = req.targetId();

        String description = null;
        if (req.description() != null) {
            String stripped = req.description().strip();
            if (!stripped.isEmpty()) {
                if (stripped.length() > MAX_DESCRIPTION_LENGTH) {
                    throw new BusinessException(ErrorCode.BAD_REQUEST, "补充说明不能超过 300 字");
                }
                description = stripped;
            }
        }

        validateTargetVisible(reporterId, targetType, targetId);

        Long existing = reportMapper.selectCount(new LambdaQueryWrapper<Report>()
                .eq(Report::getReporterId, reporterId)
                .eq(Report::getTargetType, targetType.name())
                .eq(Report::getTargetId, targetId));
        if (existing != null && existing > 0) {
            throw new BusinessException(ErrorCode.ALREADY_REPORTED);
        }

        Report report = new Report();
        report.setReporterId(reporterId);
        report.setTargetType(targetType.name());
        report.setTargetId(targetId);
        report.setReason(reason.name());
        report.setDescription(description);
        report.setStatus(ReportStatus.PENDING.name());
        report.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        try {
            reportMapper.insert(report);
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.ALREADY_REPORTED);
        }
        return new ReportSubmitResponse(report.getId(), ReportStatus.PENDING.name());
    }

    public long countPendingReports() {
        Long count = reportMapper.selectCount(new LambdaQueryWrapper<Report>()
                .eq(Report::getStatus, ReportStatus.PENDING.name()));
        return count == null ? 0L : count;
    }

    public PageResult<AdminReportItem> listReportsForAdmin(String rawStatus, String rawTargetType,
                                                           Integer page, Integer pageSize) {
        LambdaQueryWrapper<Report> qw = new LambdaQueryWrapper<>();
        if (rawStatus != null && !rawStatus.isBlank()) {
            qw.eq(Report::getStatus, ReportStatus.parse(rawStatus).name());
        }
        if (rawTargetType != null && !rawTargetType.isBlank()) {
            qw.eq(Report::getTargetType, ReportTargetType.parse(rawTargetType).name());
        }
        qw.orderByDesc(Report::getCreatedAt).orderByDesc(Report::getId);

        Page<Report> p = PageUtils.of(page, pageSize);
        IPage<Report> result = reportMapper.selectPage(p, qw);
        List<Report> reports = result.getRecords();
        if (reports.isEmpty()) {
            return PageUtils.result(result, List.of());
        }

        Set<Long> userIds = new HashSet<>();
        Set<Long> postIds = new HashSet<>();
        Set<Long> commentIds = new HashSet<>();
        Set<Long> teamIds = new HashSet<>();
        for (Report r : reports) {
            userIds.add(r.getReporterId());
            if (ReportTargetType.USER.name().equals(r.getTargetType())) {
                userIds.add(r.getTargetId());
            } else if (ReportTargetType.POST.name().equals(r.getTargetType())) {
                postIds.add(r.getTargetId());
            } else if (ReportTargetType.COMMENT.name().equals(r.getTargetType())) {
                commentIds.add(r.getTargetId());
            } else if (ReportTargetType.TEAM.name().equals(r.getTargetType())) {
                teamIds.add(r.getTargetId());
            }
        }

        Map<Long, AdminPostSummary> postMap = postService.getAdminPostSummaryMap(postIds);
        Map<Long, AdminCommentSummary> commentMap = postCommentService.getAdminCommentSummaryMap(commentIds);
        Map<Long, AdminTeamSummary> teamMap = teamQueryService.getAdminTeamSummaryMap(teamIds);

        postMap.values().forEach(ps -> userIds.add(ps.authorId()));
        commentMap.values().forEach(cs -> userIds.add(cs.authorId()));
        teamMap.values().forEach(ts -> userIds.add(ts.leaderId()));

        Map<Long, AdminUserBrief> userMap = userAdminService.getUserBriefMap(userIds);

        List<AdminReportItem> items = new ArrayList<>(reports.size());
        for (Report r : reports) {
            String summary = "";
            boolean targetClosed = false;
            AdminUserBrief targetAuthor = null;

            if (ReportTargetType.USER.name().equals(r.getTargetType())) {
                AdminUserBrief u = userMap.get(r.getTargetId());
                if (u != null) {
                    targetAuthor = u;
                    summary = u.nickname() + "（@" + u.username() + "）";
                    targetClosed = "BANNED".equals(u.status());
                } else {
                    summary = "用户 #" + r.getTargetId();
                    targetClosed = true;
                }
            } else if (ReportTargetType.POST.name().equals(r.getTargetType())) {
                AdminPostSummary ps = postMap.get(r.getTargetId());
                if (ps != null) {
                    targetAuthor = userMap.get(ps.authorId());
                    summary = truncate(ps.content());
                    targetClosed = ps.deleted();
                } else {
                    summary = "动态 #" + r.getTargetId();
                    targetClosed = true;
                }
            } else if (ReportTargetType.COMMENT.name().equals(r.getTargetType())) {
                AdminCommentSummary cs = commentMap.get(r.getTargetId());
                if (cs != null) {
                    targetAuthor = userMap.get(cs.authorId());
                    summary = truncate(cs.content());
                    targetClosed = cs.deleted();
                } else {
                    summary = "评论 #" + r.getTargetId();
                    targetClosed = true;
                }
            } else if (ReportTargetType.TEAM.name().equals(r.getTargetType())) {
                AdminTeamSummary ts = teamMap.get(r.getTargetId());
                if (ts != null) {
                    targetAuthor = userMap.get(ts.leaderId());
                    summary = truncate(ts.title());
                    targetClosed = TeamStatus.DISSOLVED.name().equals(ts.status());
                } else {
                    summary = "队伍 #" + r.getTargetId();
                    targetClosed = true;
                }
            }

            items.add(new AdminReportItem(
                    r.getId(),
                    r.getTargetType(),
                    r.getTargetId(),
                    summary,
                    targetClosed,
                    targetAuthor,
                    userMap.get(r.getReporterId()),
                    r.getReason(),
                    r.getDescription(),
                    r.getStatus(),
                    r.getHandlerId(),
                    r.getHandleAction(),
                    r.getHandledAt(),
                    r.getCreatedAt()
            ));
        }
        return PageUtils.result(result, items);
    }

    private void validateTargetVisible(Long reporterId, ReportTargetType targetType, Long targetId) {
        switch (targetType) {
            case USER -> {
                if (reporterId.equals(targetId)) {
                    throw new BusinessException(ErrorCode.BAD_REQUEST, "不能举报自己");
                }
                if (!userService.isReportableUser(targetId)
                        || relationService.isBlockedEitherWay(reporterId, targetId)) {
                    throw new BusinessException(ErrorCode.USER_NOT_FOUND);
                }
            }
            case POST -> postAccessService.requireVisiblePost(targetId, reporterId);
            case COMMENT -> postCommentService.requireReportableComment(targetId, reporterId);
            case TEAM -> teamQueryService.requireReportableTeam(targetId, reporterId);
        }
    }

    private static String truncate(String text) {
        if (text == null || text.isBlank()) {
            return "[图片动态]";
        }
        String stripped = text.strip();
        if (stripped.length() <= SUMMARY_MAX_LENGTH) {
            return stripped;
        }
        return stripped.substring(0, SUMMARY_MAX_LENGTH) + "…";
    }
}
