package com.unilink.moderation.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.service.RelationService;
import com.unilink.moderation.ReportReason;
import com.unilink.moderation.ReportStatus;
import com.unilink.moderation.ReportTargetType;
import com.unilink.moderation.dto.CreateReportRequest;
import com.unilink.moderation.dto.ReportSubmitResponse;
import com.unilink.moderation.entity.Report;
import com.unilink.moderation.mapper.ReportMapper;
import com.unilink.post.service.PostAccessService;
import com.unilink.post.service.PostCommentService;
import com.unilink.team.service.TeamQueryService;
import com.unilink.user.service.UserService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.ZoneOffset;

@Service
public class ReportService {

    private static final int MAX_DESCRIPTION_LENGTH = 300;

    private final ReportMapper reportMapper;
    private final UserService userService;
    private final RelationService relationService;
    private final PostAccessService postAccessService;
    private final PostCommentService postCommentService;
    private final TeamQueryService teamQueryService;

    public ReportService(ReportMapper reportMapper,
                         UserService userService,
                         RelationService relationService,
                         PostAccessService postAccessService,
                         PostCommentService postCommentService,
                         TeamQueryService teamQueryService) {
        this.reportMapper = reportMapper;
        this.userService = userService;
        this.relationService = relationService;
        this.postAccessService = postAccessService;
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
}
