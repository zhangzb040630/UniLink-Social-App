package com.unilink.team.service;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.unilink.chat.service.ConversationService;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.team.TeamJoinType;
import com.unilink.team.TeamMemberRole;
import com.unilink.team.TeamStatus;
import com.unilink.team.TeamVisibility;
import com.unilink.team.dto.CreateTeamRequest;
import com.unilink.team.dto.TeamDetail;
import com.unilink.team.dto.UpdateTeamRequest;
import com.unilink.team.entity.Team;
import com.unilink.team.entity.TeamMember;
import com.unilink.team.mapper.TeamMapper;
import com.unilink.team.mapper.TeamMemberMapper;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.time.ZoneOffset;

@Service
public class TeamService {

    private static final int MAX_TITLE_LENGTH = 30;
    private static final int MAX_DESCRIPTION_LENGTH = 500;
    private static final int MAX_LOCATION_LENGTH = 100;
    private static final int MAX_QUESTION_LENGTH = 100;
    private static final int MAX_ANNOUNCEMENT_LENGTH = 500;
    private static final int MIN_MAX_MEMBERS = 2;
    private static final int MAX_MAX_MEMBERS = 500;
    private static final int MIN_PASSWORD_LENGTH = 6;
    private static final int MAX_PASSWORD_LENGTH = 20;

    private final TeamMapper teamMapper;
    private final TeamMemberMapper teamMemberMapper;
    private final TeamQueryService teamQueryService;
    private final ConversationService conversationService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final PasswordEncoder passwordEncoder;

    public TeamService(TeamMapper teamMapper,
                       TeamMemberMapper teamMemberMapper,
                       TeamQueryService teamQueryService,
                       ConversationService conversationService,
                       SensitiveWordFilter sensitiveWordFilter,
                       PasswordEncoder passwordEncoder) {
        this.teamMapper = teamMapper;
        this.teamMemberMapper = teamMemberMapper;
        this.teamQueryService = teamQueryService;
        this.conversationService = conversationService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.passwordEncoder = passwordEncoder;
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
