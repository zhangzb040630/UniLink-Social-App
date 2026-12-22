package com.unilink.team.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.chat.service.ConversationService;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.lock.RedisLockHelper;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.friend.service.RelationService;
import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.service.NotificationService;
import com.unilink.team.TeamJoinRequestStatus;
import com.unilink.team.TeamJoinType;
import com.unilink.team.TeamMemberRole;
import com.unilink.team.TeamStatus;
import com.unilink.team.TeamVisibility;
import com.unilink.team.dto.CreateTeamRequest;
import com.unilink.team.dto.JoinTeamRequest;
import com.unilink.team.dto.TeamDetail;
import com.unilink.team.dto.TeamFavoriteResponse;
import com.unilink.team.dto.TeamJoinRequestDto;
import com.unilink.team.dto.TeamLikeResponse;
import com.unilink.team.dto.UpdateTeamRequest;
import com.unilink.team.entity.Team;
import com.unilink.team.entity.TeamJoinRequest;
import com.unilink.team.entity.TeamMember;
import com.unilink.team.mapper.TeamFavoriteMapper;
import com.unilink.team.mapper.TeamJoinRequestMapper;
import com.unilink.team.mapper.TeamLikeMapper;
import com.unilink.team.mapper.TeamMapper;
import com.unilink.team.mapper.TeamMemberMapper;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Service
public class TeamService {

    private static final int MAX_TITLE_LENGTH = 30;
    private static final int MAX_DESCRIPTION_LENGTH = 500;
    private static final int MAX_LOCATION_LENGTH = 100;
    private static final int MAX_QUESTION_LENGTH = 100;
    private static final int MAX_ANSWER_LENGTH = 200;
    private static final int MAX_ANNOUNCEMENT_LENGTH = 500;
    private static final int MIN_MAX_MEMBERS = 2;
    private static final int MAX_MAX_MEMBERS = 500;
    private static final int MIN_PASSWORD_LENGTH = 6;
    private static final int MAX_PASSWORD_LENGTH = 20;
    private static final Duration TEAM_LOCK_TTL = Duration.ofSeconds(5);

    private final TeamMapper teamMapper;
    private final TeamMemberMapper teamMemberMapper;
    private final TeamJoinRequestMapper teamJoinRequestMapper;
    private final TeamLikeMapper teamLikeMapper;
    private final TeamFavoriteMapper teamFavoriteMapper;
    private final TeamQueryService teamQueryService;
    private final ConversationService conversationService;
    private final RelationService relationService;
    private final UserService userService;
    private final UserCardAssembler userCardAssembler;
    private final NotificationService notificationService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final PasswordEncoder passwordEncoder;
    private final RedisLockHelper redisLockHelper;
    private final TransactionTemplate txTemplate;

    public TeamService(TeamMapper teamMapper,
                       TeamMemberMapper teamMemberMapper,
                       TeamJoinRequestMapper teamJoinRequestMapper,
                       TeamLikeMapper teamLikeMapper,
                       TeamFavoriteMapper teamFavoriteMapper,
                       TeamQueryService teamQueryService,
                       ConversationService conversationService,
                       RelationService relationService,
                       UserService userService,
                       UserCardAssembler userCardAssembler,
                       NotificationService notificationService,
                       SensitiveWordFilter sensitiveWordFilter,
                       PasswordEncoder passwordEncoder,
                       RedisLockHelper redisLockHelper,
                       PlatformTransactionManager transactionManager) {
        this.teamMapper = teamMapper;
        this.teamMemberMapper = teamMemberMapper;
        this.teamJoinRequestMapper = teamJoinRequestMapper;
        this.teamLikeMapper = teamLikeMapper;
        this.teamFavoriteMapper = teamFavoriteMapper;
        this.teamQueryService = teamQueryService;
        this.conversationService = conversationService;
        this.relationService = relationService;
        this.userService = userService;
        this.userCardAssembler = userCardAssembler;
        this.notificationService = notificationService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.passwordEncoder = passwordEncoder;
        this.redisLockHelper = redisLockHelper;
        this.txTemplate = new TransactionTemplate(transactionManager);
    }

    @Transactional
    public TeamDetail create(Long leaderId, CreateTeamRequest req) {
        String title = validateTitle(req.title());
        String description = validateDescription(req.description());
        String coverUrl = validateCoverUrl(req.coverUrl());
        String location = validateLocation(req.location());
        TeamVisibility visibility = TeamVisibility.parse(req.visibility());
        TeamJoinType joinType = TeamJoinType.parse(req.joinType());
        Integer maxMembers = validateMaxMembers(req.maxMembers());

        String joinQuestion = null;
        String passwordHash = null;
        if (joinType == TeamJoinType.APPROVAL) {
            joinQuestion = validateJoinQuestion(req.joinQuestion());
        } else if (joinType == TeamJoinType.PASSWORD) {
            passwordHash = encodePassword(req.password());
        }

        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);
        Team team = new Team();
        team.setLeaderId(leaderId);
        team.setTitle(title);
        team.setDescription(description);
        team.setCoverUrl(coverUrl);
        team.setEventTime(req.eventTime());
        team.setLocation(location);
        team.setVisibility(visibility.name());
        team.setJoinType(joinType.name());
        team.setJoinQuestion(joinQuestion);
        team.setPasswordHash(passwordHash);
        team.setMaxMembers(maxMembers);
        team.setStatus(TeamStatus.ACTIVE.name());
        team.setLikeCount(0);
        team.setFavoriteCount(0);
        team.setCreatedAt(nowUtc);
        team.setUpdatedAt(nowUtc);
        teamMapper.insert(team);

        TeamMember leaderMember = new TeamMember();
        leaderMember.setTeamId(team.getId());
        leaderMember.setUserId(leaderId);
        leaderMember.setRole(TeamMemberRole.LEADER.name());
        leaderMember.setJoinedAt(nowUtc);
        teamMemberMapper.insert(leaderMember);

        conversationService.ensureTeam(team.getId());
        conversationService.addTeamMember(team.getId(), leaderId);

        return teamQueryService.getDetail(leaderId, team.getId());
    }

    @Transactional
    public TeamDetail update(Long leaderId, Long teamId, UpdateTeamRequest req) {
        Team team = requireActiveTeamForLeader(leaderId, teamId);

        String title = validateTitle(req.title());
        String description = validateDescription(req.description());
        String coverUrl = validateCoverUrl(req.coverUrl());
        String location = validateLocation(req.location());
        TeamVisibility visibility = TeamVisibility.parse(req.visibility());
        TeamJoinType joinType = TeamJoinType.parse(req.joinType());
        Integer maxMembers = validateMaxMembers(req.maxMembers());

        int currentCount = teamMemberMapper.countByTeamId(teamId);
        if (maxMembers != null && maxMembers < currentCount) {
            throw new BusinessException(ErrorCode.MAX_MEMBERS_TOO_SMALL);
        }

        String joinQuestion = null;
        String passwordHash = null;
        if (joinType == TeamJoinType.APPROVAL) {
            joinQuestion = validateJoinQuestion(req.joinQuestion());
        } else if (joinType == TeamJoinType.PASSWORD) {
            if (req.password() != null && !req.password().isBlank()) {
                passwordHash = encodePassword(req.password());
            } else if (TeamJoinType.PASSWORD.name().equals(team.getJoinType()) && team.getPasswordHash() != null) {
                passwordHash = team.getPasswordHash();
            } else {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "密码加入队伍需设置 6-20 位密码");
            }
        }

        teamMapper.update(null, new LambdaUpdateWrapper<Team>()
                .eq(Team::getId, teamId)
                .set(Team::getTitle, title)
                .set(Team::getDescription, description)
                .set(Team::getCoverUrl, coverUrl)
                .set(Team::getEventTime, req.eventTime())
                .set(Team::getLocation, location)
                .set(Team::getVisibility, visibility.name())
                .set(Team::getJoinType, joinType.name())
                .set(Team::getJoinQuestion, joinQuestion)
                .set(Team::getPasswordHash, passwordHash)
                .set(Team::getMaxMembers, maxMembers)
                .set(Team::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));

        return teamQueryService.getDetail(leaderId, teamId);
    }

    @Transactional
    public TeamDetail updateAnnouncement(Long leaderId, Long teamId, String rawAnnouncement) {
        requireActiveTeamForLeader(leaderId, teamId);
        String announcement = trimToNull(rawAnnouncement);
        if (announcement != null) {
            if (announcement.length() > MAX_ANNOUNCEMENT_LENGTH) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "公告不能超过 500 字");
            }
            sensitiveWordFilter.check(announcement);
        }
        teamMapper.update(null, new LambdaUpdateWrapper<Team>()
                .eq(Team::getId, teamId)
                .set(Team::getAnnouncement, announcement)
                .set(Team::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
        return teamQueryService.getDetail(leaderId, teamId);
    }

    public TeamDetail join(Long userId, Long teamId, JoinTeamRequest req) {
        return redisLockHelper.executeWithLock("lock:team:" + teamId, TEAM_LOCK_TTL,
                () -> txTemplate.execute(status -> doJoin(userId, teamId, req)));
    }

    private TeamDetail doJoin(Long userId, Long teamId, JoinTeamRequest req) {
        Team team = requireActiveNotEndedTeamForJoin(userId, teamId);
        if (TeamJoinType.APPROVAL.name().equals(team.getJoinType())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "该队伍需要答题审核，请提交入队申请");
        }
        if (TeamJoinType.PASSWORD.name().equals(team.getJoinType())) {
            String password = req == null ? null : req.password();
            if (password == null || !passwordEncoder.matches(password, team.getPasswordHash())) {
                throw new BusinessException(ErrorCode.WRONG_PASSWORD);
            }
        }
        ensureNotFull(team);
        addMemberInternal(team.getId(), userId);
        return teamQueryService.getDetail(userId, teamId);
    }

    @Transactional
    public TeamJoinRequestDto createJoinRequest(Long userId, Long teamId, String rawAnswer) {
        Team team = requireActiveNotEndedTeamForJoin(userId, teamId);
        if (!TeamJoinType.APPROVAL.name().equals(team.getJoinType())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "该队伍无需答题申请");
        }
        String answer = rawAnswer == null ? "" : rawAnswer.strip();
        if (answer.isEmpty() || answer.length() > MAX_ANSWER_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "申请答案需为 1-200 字");
        }
        sensitiveWordFilter.check(answer);
        Long pendingCount = teamJoinRequestMapper.selectCount(new LambdaQueryWrapper<TeamJoinRequest>()
                .eq(TeamJoinRequest::getTeamId, teamId)
                .eq(TeamJoinRequest::getUserId, userId)
                .eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name()));
        if (pendingCount != null && pendingCount > 0) {
            throw new BusinessException(ErrorCode.JOIN_PENDING);
        }
        ensureNotFull(team);

        TeamJoinRequest joinReq = new TeamJoinRequest();
        joinReq.setTeamId(teamId);
        joinReq.setUserId(userId);
        joinReq.setAnswerText(answer);
        joinReq.setStatus(TeamJoinRequestStatus.PENDING.name());
        joinReq.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        teamJoinRequestMapper.insert(joinReq);

        String actor = userService.getNickname(userId);
        notificationService.create(team.getLeaderId(), NotificationType.TEAM_APPLY, userId,
                TargetType.TEAM, teamId, actor + " 申请加入你的队伍「" + team.getTitle() + "」");
        UserCard applicant = userCardAssembler.assembleCard(userId);
        return toJoinRequestDto(joinReq, applicant);
    }

    @Transactional
    public void cancelJoinRequest(Long userId, Long teamId, Long reqId) {
        TeamJoinRequest req = teamJoinRequestMapper.selectById(reqId);
        if (req == null || !teamId.equals(req.getTeamId()) || !userId.equals(req.getUserId())) {
            throw new BusinessException(ErrorCode.JOIN_REQUEST_NOT_FOUND);
        }
        int updated = teamJoinRequestMapper.updateStatusIfPending(reqId, TeamJoinRequestStatus.CANCELLED.name());
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该申请已无法撤回");
        }
    }

    public PageResult<TeamJoinRequestDto> listJoinRequests(Long leaderId, Long teamId, String rawStatus,
                                                           Integer page, Integer pageSize) {
        requireActiveTeamForLeader(leaderId, teamId);
        String status = (rawStatus == null || rawStatus.isBlank())
                ? TeamJoinRequestStatus.PENDING.name()
                : rawStatus.strip().toUpperCase(Locale.ROOT);
        LambdaQueryWrapper<TeamJoinRequest> qw = new LambdaQueryWrapper<TeamJoinRequest>()
                .eq(TeamJoinRequest::getTeamId, teamId);
        if ("PENDING".equals(status)) {
            qw.eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name());
        } else if ("HANDLED".equals(status)) {
            qw.in(TeamJoinRequest::getStatus,
                    List.of(TeamJoinRequestStatus.APPROVED.name(), TeamJoinRequestStatus.REJECTED.name()));
        } else {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "status 参数仅支持 PENDING 或 HANDLED");
        }
        qw.orderByDesc(TeamJoinRequest::getCreatedAt).orderByDesc(TeamJoinRequest::getId);

        Page<TeamJoinRequest> p = PageUtils.of(page, pageSize);
        IPage<TeamJoinRequest> result = teamJoinRequestMapper.selectPage(p, qw);
        List<TeamJoinRequest> rows = result.getRecords();
        if (rows.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> userIds = rows.stream().map(TeamJoinRequest::getUserId).toList();
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(userIds);
        List<TeamJoinRequestDto> dtos = rows.stream()
                .map(r -> toJoinRequestDto(r, cardMap.get(r.getUserId())))
                .toList();
        return PageUtils.result(result, dtos);
    }

    public void approveJoinRequest(Long leaderId, Long teamId, Long reqId) {
        redisLockHelper.runWithLock("lock:team:" + teamId, TEAM_LOCK_TTL,
                () -> txTemplate.executeWithoutResult(status -> doApprove(leaderId, teamId, reqId)));
    }

    private void doApprove(Long leaderId, Long teamId, Long reqId) {
        Team team = requireActiveTeamForLeader(leaderId, teamId);
        TeamJoinRequest req = teamJoinRequestMapper.selectById(reqId);
        if (req == null || !teamId.equals(req.getTeamId())) {
            throw new BusinessException(ErrorCode.JOIN_REQUEST_NOT_FOUND);
        }
        if (!TeamJoinRequestStatus.PENDING.name().equals(req.getStatus())) {
            throw new BusinessException(ErrorCode.CONFLICT, "该入队申请已被处理");
        }
        if (TeamQueryService.isEnded(team, LocalDateTime.now(ZoneOffset.UTC))) {
            throw new BusinessException(ErrorCode.TEAM_ENDED);
        }
        Long applicantId = req.getUserId();
        if (!userService.isActiveUser(applicantId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (isMember(teamId, applicantId)) {
            throw new BusinessException(ErrorCode.ALREADY_MEMBER);
        }
        if (TeamVisibility.PRIVATE.name().equals(team.getVisibility())
                && !relationService.areFriends(applicantId, team.getLeaderId())) {
            throw new BusinessException(ErrorCode.PRIVATE_FORBIDDEN);
        }
        ensureNotFull(team);
        int updated = teamJoinRequestMapper.updateStatusIfPending(reqId, TeamJoinRequestStatus.APPROVED.name());
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该入队申请已被处理");
        }
        addMemberInternal(teamId, applicantId);
        notificationService.create(applicantId, NotificationType.TEAM_APPROVED, leaderId,
                TargetType.TEAM, teamId, "你已加入队伍「" + team.getTitle() + "」");
    }

    @Transactional
    public void rejectJoinRequest(Long leaderId, Long teamId, Long reqId) {
        Team team = requireActiveTeamForLeader(leaderId, teamId);
        TeamJoinRequest req = teamJoinRequestMapper.selectById(reqId);
        if (req == null || !teamId.equals(req.getTeamId())) {
            throw new BusinessException(ErrorCode.JOIN_REQUEST_NOT_FOUND);
        }
        int updated = teamJoinRequestMapper.updateStatusIfPending(reqId, TeamJoinRequestStatus.REJECTED.name());
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该入队申请已被处理");
        }
        notificationService.create(req.getUserId(), NotificationType.TEAM_REJECTED, leaderId,
                TargetType.TEAM, teamId, "加入队伍「" + team.getTitle() + "」的申请未通过");
    }

    @Transactional
    public void removeMember(Long leaderId, Long teamId, Long targetUserId) {
        Team team = requireActiveTeamForLeader(leaderId, teamId);
        if (leaderId.equals(targetUserId)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不能移除队长自己");
        }
        int deleted = teamMemberMapper.delete(new LambdaQueryWrapper<TeamMember>()
                .eq(TeamMember::getTeamId, teamId)
                .eq(TeamMember::getUserId, targetUserId));
        if (deleted == 0) {
            throw new BusinessException(ErrorCode.NOT_MEMBER, "该用户不是队伍成员");
        }
        conversationService.removeTeamMember(teamId, targetUserId);
        notificationService.create(targetUserId, NotificationType.TEAM_REMOVED, leaderId,
                TargetType.TEAM, teamId, "你已被移出队伍「" + team.getTitle() + "」");
    }

    @Transactional
    public void leave(Long userId, Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamStatus.DISSOLVED.name().equals(team.getStatus())) {
            throw new BusinessException(ErrorCode.TEAM_DISSOLVED);
        }
        if (userId.equals(team.getLeaderId())) {
            throw new BusinessException(ErrorCode.LEADER_CANNOT_LEAVE);
        }
        int deleted = teamMemberMapper.delete(new LambdaQueryWrapper<TeamMember>()
                .eq(TeamMember::getTeamId, teamId)
                .eq(TeamMember::getUserId, userId));
        if (deleted == 0) {
            throw new BusinessException(ErrorCode.NOT_MEMBER);
        }
        conversationService.removeTeamMember(teamId, userId);
    }

    @Transactional
    public void dissolve(Long leaderId, Long teamId) {
        Team team = requireActiveTeamForLeader(leaderId, teamId);
        dissolveInternal(team, leaderId);
    }

    @Transactional
    public void dissolveByAdmin(Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamStatus.DISSOLVED.name().equals(team.getStatus())) {
            return;
        }
        dissolveInternal(team, null);
    }

    @Transactional
    public int dissolveActiveTeamsByLeader(Long leaderId) {
        List<Team> activeTeams = teamMapper.selectList(new LambdaQueryWrapper<Team>()
                .eq(Team::getLeaderId, leaderId)
                .eq(Team::getStatus, TeamStatus.ACTIVE.name()));
        for (Team team : activeTeams) {
            dissolveInternal(team, null);
        }
        return activeTeams.size();
    }

    private void dissolveInternal(Team team, Long actorId) {
        Long teamId = team.getId();
        teamMapper.update(null, new LambdaUpdateWrapper<Team>()
                .eq(Team::getId, teamId)
                .eq(Team::getStatus, TeamStatus.ACTIVE.name())
                .set(Team::getStatus, TeamStatus.DISSOLVED.name())
                .set(Team::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
        teamJoinRequestMapper.cancelAllPendingByTeamId(teamId);
        List<TeamMember> members = teamMemberMapper.selectList(
                new LambdaQueryWrapper<TeamMember>().eq(TeamMember::getTeamId, teamId));
        for (TeamMember member : members) {
            if (!team.getLeaderId().equals(member.getUserId())) {
                notificationService.create(member.getUserId(), NotificationType.TEAM_DISSOLVED, actorId,
                        TargetType.TEAM, teamId, "队伍「" + team.getTitle() + "」已解散");
            }
        }
    }

    @Transactional
    public TeamLikeResponse like(Long userId, Long teamId) {
        Team team = requireVisibleActiveTeam(userId, teamId);
        int inserted = teamLikeMapper.insertIgnore(teamId, userId);
        if (inserted == 1) {
            teamMapper.incrementLikeCount(teamId);
            String actor = userService.getNickname(userId);
            notificationService.create(team.getLeaderId(), NotificationType.TEAM_LIKE, userId,
                    TargetType.TEAM, teamId, actor + " 赞了你的队伍「" + team.getTitle() + "」");
        }
        Team latest = teamMapper.selectById(teamId);
        return new TeamLikeResponse(true, latest == null || latest.getLikeCount() == null ? 0 : latest.getLikeCount());
    }

    @Transactional
    public TeamLikeResponse unlike(Long userId, Long teamId) {
        requireVisibleActiveTeam(userId, teamId);
        int deleted = teamLikeMapper.deleteByTeamAndUser(teamId, userId);
        if (deleted == 1) {
            teamMapper.decrementLikeCount(teamId);
        }
        Team latest = teamMapper.selectById(teamId);
        return new TeamLikeResponse(false, latest == null || latest.getLikeCount() == null ? 0 : latest.getLikeCount());
    }

    @Transactional
    public TeamFavoriteResponse favorite(Long userId, Long teamId) {
        Team team = requireVisibleActiveTeam(userId, teamId);
        int inserted = teamFavoriteMapper.insertIgnore(teamId, userId);
        if (inserted == 1) {
            teamMapper.incrementFavoriteCount(teamId);
            String actor = userService.getNickname(userId);
            notificationService.create(team.getLeaderId(), NotificationType.TEAM_FAVORITE, userId,
                    TargetType.TEAM, teamId, actor + " 收藏了你的队伍「" + team.getTitle() + "」");
        }
        Team latest = teamMapper.selectById(teamId);
        return new TeamFavoriteResponse(true, latest == null || latest.getFavoriteCount() == null ? 0 : latest.getFavoriteCount());
    }

    @Transactional
    public TeamFavoriteResponse unfavorite(Long userId, Long teamId) {
        requireVisibleActiveTeam(userId, teamId);
        int deleted = teamFavoriteMapper.deleteByTeamAndUser(teamId, userId);
        if (deleted == 1) {
            teamMapper.decrementFavoriteCount(teamId);
        }
        Team latest = teamMapper.selectById(teamId);
        return new TeamFavoriteResponse(false, latest == null || latest.getFavoriteCount() == null ? 0 : latest.getFavoriteCount());
    }

    private Team requireVisibleActiveTeam(Long userId, Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamStatus.DISSOLVED.name().equals(team.getStatus())) {
            throw new BusinessException(ErrorCode.TEAM_DISSOLVED);
        }
        if (!userService.isActiveUser(team.getLeaderId())) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamVisibility.PRIVATE.name().equals(team.getVisibility())
                && !userId.equals(team.getLeaderId())
                && !isMember(teamId, userId)
                && !relationService.areFriends(userId, team.getLeaderId())) {
            throw new BusinessException(ErrorCode.PRIVATE_FORBIDDEN);
        }
        return team;
    }

    private Team requireActiveNotEndedTeamForJoin(Long userId, Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamStatus.DISSOLVED.name().equals(team.getStatus())) {
            throw new BusinessException(ErrorCode.TEAM_DISSOLVED);
        }
        if (TeamQueryService.isEnded(team, LocalDateTime.now(ZoneOffset.UTC))) {
            throw new BusinessException(ErrorCode.TEAM_ENDED);
        }
        if (isMember(teamId, userId)) {
            throw new BusinessException(ErrorCode.ALREADY_MEMBER);
        }
        if (TeamVisibility.PRIVATE.name().equals(team.getVisibility())
                && !userId.equals(team.getLeaderId())
                && !relationService.areFriends(userId, team.getLeaderId())) {
            throw new BusinessException(ErrorCode.PRIVATE_FORBIDDEN);
        }
        return team;
    }

    private void ensureNotFull(Team team) {
        if (team.getMaxMembers() != null) {
            int currentCount = teamMemberMapper.countByTeamId(team.getId());
            if (currentCount >= team.getMaxMembers()) {
                throw new BusinessException(ErrorCode.TEAM_FULL);
            }
        }
    }

    private boolean isMember(Long teamId, Long userId) {
        Long cnt = teamMemberMapper.selectCount(new LambdaQueryWrapper<TeamMember>()
                .eq(TeamMember::getTeamId, teamId)
                .eq(TeamMember::getUserId, userId));
        return cnt != null && cnt > 0;
    }

    private void addMemberInternal(Long teamId, Long userId) {
        TeamMember member = new TeamMember();
        member.setTeamId(teamId);
        member.setUserId(userId);
        member.setRole(TeamMemberRole.MEMBER.name());
        member.setJoinedAt(LocalDateTime.now(ZoneOffset.UTC));
        teamMemberMapper.insert(member);
        conversationService.addTeamMember(teamId, userId);
    }

    private static TeamJoinRequestDto toJoinRequestDto(TeamJoinRequest r, UserCard applicant) {
        return new TeamJoinRequestDto(
                r.getId(),
                r.getTeamId(),
                applicant,
                r.getAnswerText(),
                r.getStatus(),
                r.getCreatedAt(),
                r.getHandledAt()
        );
    }

    protected Team requireActiveTeamForLeader(Long leaderId, Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamStatus.DISSOLVED.name().equals(team.getStatus())) {
            throw new BusinessException(ErrorCode.TEAM_DISSOLVED);
        }
        if (!leaderId.equals(team.getLeaderId())) {
            throw new BusinessException(ErrorCode.NOT_LEADER);
        }
        return team;
    }

    private String validateTitle(String raw) {
        String title = raw == null ? "" : raw.strip();
        if (title.isEmpty() || title.length() > MAX_TITLE_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "队伍标题需为 1-30 字");
        }
        sensitiveWordFilter.check(title);
        return title;
    }

    private String validateDescription(String raw) {
        String desc = trimToNull(raw);
        if (desc != null) {
            if (desc.length() > MAX_DESCRIPTION_LENGTH) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "队伍描述不能超过 500 字");
            }
            sensitiveWordFilter.check(desc);
        }
        return desc;
    }

    private String validateCoverUrl(String raw) {
        String url = trimToNull(raw);
        if (url != null) {
            if (url.length() > 255 || !url.startsWith("/uploads/") || url.contains("..")) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "封面图片地址不合法");
            }
        }
        return url;
    }

    private String validateLocation(String raw) {
        String loc = trimToNull(raw);
        if (loc != null && loc.length() > MAX_LOCATION_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "活动地点不能超过 100 字");
        }
        return loc;
    }

    private Integer validateMaxMembers(Integer maxMembers) {
        if (maxMembers != null && (maxMembers < MIN_MAX_MEMBERS || maxMembers > MAX_MAX_MEMBERS)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "人数上限需在 2-500 之间");
        }
        return maxMembers;
    }

    private String validateJoinQuestion(String raw) {
        String q = raw == null ? "" : raw.strip();
        if (q.isEmpty() || q.length() > MAX_QUESTION_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "审核问题需为 1-100 字");
        }
        sensitiveWordFilter.check(q);
        return q;
    }

    private String encodePassword(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "密码加入队伍需设置 6-20 位密码");
        }
        if (raw.length() < MIN_PASSWORD_LENGTH || raw.length() > MAX_PASSWORD_LENGTH
                || raw.getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "入队密码需为 6-20 位");
        }
        return passwordEncoder.encode(raw);
    }

    private static String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.strip();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
