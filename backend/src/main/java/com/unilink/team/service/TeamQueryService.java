package com.unilink.team.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.chat.service.ConversationService;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.service.RelationService;
import com.unilink.team.TeamJoinRequestStatus;
import com.unilink.team.TeamMemberRole;
import com.unilink.team.TeamStatus;
import com.unilink.team.TeamVisibility;
import com.unilink.team.dto.AdminTeamItem;
import com.unilink.team.dto.AdminTeamSummary;
import com.unilink.team.dto.TeamCard;
import com.unilink.team.dto.TeamDetail;
import com.unilink.team.dto.TeamInteractionRow;
import com.unilink.team.dto.TeamMemberDto;
import com.unilink.team.dto.TeamSummary;
import com.unilink.team.entity.Team;
import com.unilink.team.entity.TeamFavorite;
import com.unilink.team.entity.TeamJoinRequest;
import com.unilink.team.entity.TeamLike;
import com.unilink.team.entity.TeamMember;
import com.unilink.team.mapper.TeamFavoriteMapper;
import com.unilink.team.mapper.TeamJoinRequestMapper;
import com.unilink.team.mapper.TeamLikeMapper;
import com.unilink.team.mapper.TeamMapper;
import com.unilink.team.mapper.TeamMemberMapper;
import com.unilink.user.dto.AdminUserBrief;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserAdminService;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class TeamQueryService {

    private final TeamMapper teamMapper;
    private final TeamMemberMapper teamMemberMapper;
    private final TeamJoinRequestMapper teamJoinRequestMapper;
    private final TeamLikeMapper teamLikeMapper;
    private final TeamFavoriteMapper teamFavoriteMapper;
    private final RelationService relationService;
    private final ConversationService conversationService;
    private final UserCardAssembler userCardAssembler;
    private final UserService userService;
    private final UserAdminService userAdminService;

    public TeamQueryService(TeamMapper teamMapper,
                            TeamMemberMapper teamMemberMapper,
                            TeamJoinRequestMapper teamJoinRequestMapper,
                            TeamLikeMapper teamLikeMapper,
                            TeamFavoriteMapper teamFavoriteMapper,
                            RelationService relationService,
                            ConversationService conversationService,
                            UserCardAssembler userCardAssembler,
                            UserService userService,
                            UserAdminService userAdminService) {
        this.teamMapper = teamMapper;
        this.teamMemberMapper = teamMemberMapper;
        this.teamJoinRequestMapper = teamJoinRequestMapper;
        this.teamLikeMapper = teamLikeMapper;
        this.teamFavoriteMapper = teamFavoriteMapper;
        this.relationService = relationService;
        this.conversationService = conversationService;
        this.userCardAssembler = userCardAssembler;
        this.userService = userService;
        this.userAdminService = userAdminService;
    }

    public PageResult<TeamCard> listTeams(Long viewerId, Integer page, Integer pageSize) {
        Page<Team> p = PageUtils.of(page, pageSize);
        IPage<Team> result = teamMapper.selectVisibleTeams(p, viewerId, null);
        return PageUtils.result(result, assembleCards(result.getRecords(), viewerId, Map.of(), Map.of()));
    }

    public PageResult<TeamCard> searchTeams(Long viewerId, String rawKeyword, Integer page, Integer pageSize) {
        String keyword = rawKeyword == null ? "" : rawKeyword.strip();
        if (keyword.isEmpty() || keyword.length() > 30) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "搜索关键词需为 1-30 字");
        }
        Page<Team> p = PageUtils.of(page, pageSize);
        IPage<Team> result = teamMapper.selectVisibleTeams(p, viewerId, escapeLike(keyword));
        return PageUtils.result(result, assembleCards(result.getRecords(), viewerId, Map.of(), Map.of()));
    }

    public PageResult<TeamCard> listMyTeams(Long viewerId, String rawRole, Integer page, Integer pageSize) {
        String role = (rawRole == null || rawRole.isBlank()) ? "created" : rawRole.strip().toLowerCase(Locale.ROOT);
        Page<Team> p = PageUtils.of(page, pageSize);
        IPage<Team> result;
        if ("created".equals(role)) {
            result = teamMapper.selectMyCreatedTeams(p, viewerId);
        } else if ("joined".equals(role)) {
            result = teamMapper.selectMyJoinedTeams(p, viewerId);
        } else {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "role 参数仅支持 created 或 joined");
        }
        return PageUtils.result(result, assembleCards(result.getRecords(), viewerId, Map.of(), Map.of()));
    }

    public PageResult<TeamCard> listLikedTeams(Long viewerId, Integer page, Integer pageSize) {
        Page<TeamInteractionRow> p = PageUtils.of(page, pageSize);
        IPage<TeamInteractionRow> result = teamMapper.selectLikedTeams(p, viewerId);
        return mapInteractionPage(result, viewerId, true);
    }

    public PageResult<TeamCard> listFavoritedTeams(Long viewerId, Integer page, Integer pageSize) {
        Page<TeamInteractionRow> p = PageUtils.of(page, pageSize);
        IPage<TeamInteractionRow> result = teamMapper.selectFavoritedTeams(p, viewerId);
        return mapInteractionPage(result, viewerId, false);
    }

    public TeamSummary getSummary(Long teamId) {
        if (teamId == null) {
            return null;
        }
        return getSummaryMap(List.of(teamId)).get(teamId);
    }

    public Map<Long, TeamSummary> getSummaryMap(Collection<Long> teamIds) {
        if (teamIds == null || teamIds.isEmpty()) {
            return Map.of();
        }
        List<Long> uniqueIds = teamIds.stream().filter(id -> id != null).distinct().toList();
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        return teamMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(
                        Team::getId,
                        t -> new TeamSummary(
                                t.getId(),
                                t.getTitle(),
                                t.getCoverUrl(),
                                TeamStatus.DISSOLVED.name().equals(t.getStatus())
                        )
                ));
    }

    public TeamDetail getDetail(Long viewerId, Long teamId) {
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        List<TeamMember> members = teamMemberMapper.selectList(
                new LambdaQueryWrapper<TeamMember>().eq(TeamMember::getTeamId, teamId));
        TeamMember viewerMember = members.stream()
                .filter(m -> viewerId.equals(m.getUserId()))
                .findFirst()
                .orElse(null);

        boolean dissolved = TeamStatus.DISSOLVED.name().equals(team.getStatus());
        if (dissolved) {
            if (viewerMember == null) {
                throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
            }
        } else if (TeamVisibility.PRIVATE.name().equals(team.getVisibility())
                && viewerMember == null
                && !viewerId.equals(team.getLeaderId())
                && !relationService.areFriends(viewerId, team.getLeaderId())) {
            throw new BusinessException(ErrorCode.PRIVATE_FORBIDDEN);
        }

        members.sort(Comparator
                .comparing((TeamMember m) -> TeamMemberRole.LEADER.name().equals(m.getRole())).reversed()
                .thenComparing(TeamMember::getJoinedAt, Comparator.nullsLast(Comparator.naturalOrder()))
                .thenComparing(TeamMember::getId, Comparator.nullsLast(Comparator.naturalOrder())));

        Set<Long> userIds = members.stream().map(TeamMember::getUserId).collect(Collectors.toCollection(HashSet::new));
        userIds.add(team.getLeaderId());
        Map<Long, UserCard> userMap = userCardAssembler.assembleCardMap(userIds);

        List<TeamMemberDto> memberDtos = members.stream()
                .map(m -> new TeamMemberDto(userMap.get(m.getUserId()), m.getRole(), m.getJoinedAt()))
                .toList();

        Long myPendingRequestId = null;
        String myRole;
        Integer pendingRequestCount = null;
        if (viewerMember != null) {
            myRole = viewerMember.getRole();
            if (TeamMemberRole.LEADER.name().equals(myRole)) {
                Long cnt = teamJoinRequestMapper.selectCount(new LambdaQueryWrapper<TeamJoinRequest>()
                        .eq(TeamJoinRequest::getTeamId, teamId)
                        .eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name()));
                pendingRequestCount = cnt == null ? 0 : cnt.intValue();
            }
        } else {
            TeamJoinRequest pending = teamJoinRequestMapper.selectOne(new LambdaQueryWrapper<TeamJoinRequest>()
                    .eq(TeamJoinRequest::getTeamId, teamId)
                    .eq(TeamJoinRequest::getUserId, viewerId)
                    .eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name())
                    .last("LIMIT 1"));
            if (pending != null) {
                myRole = "PENDING";
                myPendingRequestId = pending.getId();
            } else {
                myRole = "NONE";
            }
        }

        boolean liked = !loadLikedTeamIds(viewerId, List.of(teamId)).isEmpty();
        boolean favorited = !loadFavoritedTeamIds(viewerId, List.of(teamId)).isEmpty();
        Long conversationId = viewerMember != null ? conversationService.findTeamConversationId(teamId) : null;
        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);

        return new TeamDetail(
                team.getId(),
                team.getTitle(),
                team.getDescription(),
                team.getCoverUrl(),
                userMap.get(team.getLeaderId()),
                members.size(),
                team.getMaxMembers(),
                team.getEventTime(),
                team.getLocation(),
                team.getVisibility(),
                team.getJoinType(),
                team.getJoinQuestion(),
                team.getAnnouncement(),
                isEnded(team, nowUtc),
                dissolved,
                safeInt(team.getLikeCount()),
                safeInt(team.getFavoriteCount()),
                liked,
                favorited,
                myRole,
                myPendingRequestId,
                pendingRequestCount,
                conversationId,
                memberDtos,
                team.getCreatedAt()
        );
    }

    public void requireReportableTeam(Long teamId, Long reporterId) {
        if (teamId == null) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        Team team = teamMapper.selectById(teamId);
        if (team == null || !TeamStatus.ACTIVE.name().equals(team.getStatus())) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (!userService.isActiveUser(team.getLeaderId())) {
            throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
        }
        if (TeamVisibility.PRIVATE.name().equals(team.getVisibility())
                && !reporterId.equals(team.getLeaderId())) {
            Long memberCount = teamMemberMapper.selectCount(new LambdaQueryWrapper<TeamMember>()
                    .eq(TeamMember::getTeamId, teamId)
                    .eq(TeamMember::getUserId, reporterId));
            boolean isMember = memberCount != null && memberCount > 0;
            if (!isMember && !relationService.areFriends(reporterId, team.getLeaderId())) {
                throw new BusinessException(ErrorCode.TEAM_NOT_FOUND);
            }
        }
    }

    public long countActiveTeams() {
        Long count = teamMapper.selectCount(new LambdaQueryWrapper<Team>()
                .eq(Team::getStatus, TeamStatus.ACTIVE.name()));
        return count == null ? 0L : count;
    }

    public AdminTeamSummary getAdminTeamSummary(Long teamId) {
        if (teamId == null) {
            return null;
        }
        Team team = teamMapper.selectById(teamId);
        if (team == null) {
            return null;
        }
        return new AdminTeamSummary(team.getId(), team.getLeaderId(), team.getTitle(), team.getStatus());
    }

    public Map<Long, AdminTeamSummary> getAdminTeamSummaryMap(Collection<Long> teamIds) {
        if (teamIds == null || teamIds.isEmpty()) {
            return Map.of();
        }
        Set<Long> uniqueIds = teamIds.stream().filter(id -> id != null).collect(Collectors.toCollection(LinkedHashSet::new));
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        return teamMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(
                        Team::getId,
                        t -> new AdminTeamSummary(t.getId(), t.getLeaderId(), t.getTitle(), t.getStatus())
                ));
    }

    public PageResult<AdminTeamItem> listTeamsForAdmin(String rawKeyword, String rawStatus, Integer page, Integer pageSize) {
        String status = null;
        if (rawStatus != null && !rawStatus.isBlank()) {
            status = rawStatus.strip().toUpperCase(Locale.ROOT);
            if (!TeamStatus.ACTIVE.name().equals(status) && !TeamStatus.DISSOLVED.name().equals(status)) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "status 仅支持 ACTIVE 或 DISSOLVED");
            }
        }
        String keyword = null;
        if (rawKeyword != null && !rawKeyword.isBlank()) {
            keyword = escapeLike(rawKeyword.strip());
        }
        Page<Team> p = PageUtils.of(page, pageSize);
        IPage<Team> result = teamMapper.selectAdminTeams(p, keyword, status);
        List<Team> teams = result.getRecords();
        if (teams.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> teamIds = teams.stream().map(Team::getId).toList();
        Set<Long> leaderIds = teams.stream().map(Team::getLeaderId).collect(Collectors.toSet());
        Map<Long, Integer> memberCounts = loadMemberCounts(teamIds);
        Map<Long, AdminUserBrief> leaderMap = userAdminService.getUserBriefMap(leaderIds);
        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);

        List<AdminTeamItem> items = new ArrayList<>(teams.size());
        for (Team t : teams) {
            AdminUserBrief leader = leaderMap.get(t.getLeaderId());
            items.add(new AdminTeamItem(
                    t.getId(),
                    t.getTitle(),
                    t.getDescription(),
                    t.getCoverUrl(),
                    t.getLeaderId(),
                    leader == null ? null : leader.username(),
                    leader == null ? null : leader.nickname(),
                    t.getVisibility(),
                    t.getJoinType(),
                    memberCounts.getOrDefault(t.getId(), 0),
                    t.getMaxMembers(),
                    t.getEventTime(),
                    t.getLocation(),
                    t.getStatus(),
                    isEnded(t, nowUtc),
                    t.getCreatedAt()
            ));
        }
        return PageUtils.result(result, items);
    }

    private PageResult<TeamCard> mapInteractionPage(IPage<TeamInteractionRow> page, Long viewerId, boolean isLike) {
        List<TeamInteractionRow> rows = page.getRecords();
        if (rows.isEmpty()) {
            return PageUtils.result(page, List.of());
        }
        List<Team> teams = new ArrayList<>(rows.size());
        Map<Long, LocalDateTime> likedAtMap = new HashMap<>();
        Map<Long, LocalDateTime> favoritedAtMap = new HashMap<>();
        for (TeamInteractionRow row : rows) {
            teams.add(toTeam(row));
            if (isLike && row.getLikedAt() != null) {
                likedAtMap.put(row.getId(), row.getLikedAt());
            } else if (!isLike && row.getFavoritedAt() != null) {
                favoritedAtMap.put(row.getId(), row.getFavoritedAt());
            }
        }
        return PageUtils.result(page, assembleCards(teams, viewerId, likedAtMap, favoritedAtMap));
    }

    public List<TeamCard> assembleCards(List<Team> teams, Long viewerId,
                                        Map<Long, LocalDateTime> likedAtMap,
                                        Map<Long, LocalDateTime> favoritedAtMap) {
        if (teams == null || teams.isEmpty()) {
            return List.of();
        }
        List<Long> teamIds = teams.stream().map(Team::getId).toList();
        Set<Long> leaderIds = teams.stream().map(Team::getLeaderId).collect(Collectors.toSet());
        Map<Long, UserCard> leaderMap = userCardAssembler.assembleCardMap(leaderIds);
        Map<Long, Integer> memberCounts = loadMemberCounts(teamIds);
        Map<Long, String> myRoles = loadMyRoles(viewerId, teamIds);
        Set<Long> likedIds = loadLikedTeamIds(viewerId, teamIds);
        Set<Long> favoritedIds = loadFavoritedTeamIds(viewerId, teamIds);
        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);

        List<TeamCard> cards = new ArrayList<>(teams.size());
        for (Team t : teams) {
            cards.add(new TeamCard(
                    t.getId(),
                    t.getTitle(),
                    t.getCoverUrl(),
                    leaderMap.get(t.getLeaderId()),
                    memberCounts.getOrDefault(t.getId(), 0),
                    t.getMaxMembers(),
                    t.getEventTime(),
                    t.getLocation(),
                    t.getVisibility(),
                    t.getJoinType(),
                    isEnded(t, nowUtc),
                    safeInt(t.getLikeCount()),
                    safeInt(t.getFavoriteCount()),
                    likedIds.contains(t.getId()),
                    favoritedIds.contains(t.getId()),
                    myRoles.getOrDefault(t.getId(), "NONE"),
                    likedAtMap.get(t.getId()),
                    favoritedAtMap.get(t.getId())
            ));
        }
        return cards;
    }

    private Map<Long, Integer> loadMemberCounts(List<Long> teamIds) {
        List<Map<String, Object>> rows = teamMemberMapper.selectMemberCounts(teamIds);
        Map<Long, Integer> map = new HashMap<>();
        for (Map<String, Object> row : rows) {
            Object teamIdObj = row.get("teamId");
            Object cntObj = row.get("cnt");
            if (teamIdObj != null && cntObj != null) {
                map.put(((Number) teamIdObj).longValue(), ((Number) cntObj).intValue());
            }
        }
        return map;
    }

    private Map<Long, String> loadMyRoles(Long viewerId, List<Long> teamIds) {
        Map<Long, String> roleMap = new HashMap<>();
        List<TeamMember> myMembers = teamMemberMapper.selectList(new LambdaQueryWrapper<TeamMember>()
                .eq(TeamMember::getUserId, viewerId)
                .in(TeamMember::getTeamId, teamIds));
        for (TeamMember tm : myMembers) {
            roleMap.put(tm.getTeamId(), tm.getRole());
        }
        List<Long> missing = teamIds.stream().filter(id -> !roleMap.containsKey(id)).toList();
        if (!missing.isEmpty()) {
            List<TeamJoinRequest> pendings = teamJoinRequestMapper.selectList(new LambdaQueryWrapper<TeamJoinRequest>()
                    .eq(TeamJoinRequest::getUserId, viewerId)
                    .eq(TeamJoinRequest::getStatus, TeamJoinRequestStatus.PENDING.name())
                    .in(TeamJoinRequest::getTeamId, missing));
            for (TeamJoinRequest req : pendings) {
                roleMap.put(req.getTeamId(), "PENDING");
            }
        }
        return roleMap;
    }

    private Set<Long> loadLikedTeamIds(Long viewerId, List<Long> teamIds) {
        return teamLikeMapper.selectList(new LambdaQueryWrapper<TeamLike>()
                        .eq(TeamLike::getUserId, viewerId)
                        .in(TeamLike::getTeamId, teamIds))
                .stream()
                .map(TeamLike::getTeamId)
                .collect(Collectors.toSet());
    }

    private Set<Long> loadFavoritedTeamIds(Long viewerId, List<Long> teamIds) {
        return teamFavoriteMapper.selectList(new LambdaQueryWrapper<TeamFavorite>()
                        .eq(TeamFavorite::getUserId, viewerId)
                        .in(TeamFavorite::getTeamId, teamIds))
                .stream()
                .map(TeamFavorite::getTeamId)
                .collect(Collectors.toSet());
    }

    public static boolean isEnded(Team team, LocalDateTime nowUtc) {
        return team.getEventTime() != null && team.getEventTime().isBefore(nowUtc);
    }

    private static int safeInt(Integer value) {
        return value == null ? 0 : value;
    }

    private static String escapeLike(String input) {
        return input.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }

    private static Team toTeam(TeamInteractionRow r) {
        Team t = new Team();
        t.setId(r.getId());
        t.setLeaderId(r.getLeaderId());
        t.setTitle(r.getTitle());
        t.setDescription(r.getDescription());
        t.setCoverUrl(r.getCoverUrl());
        t.setEventTime(r.getEventTime());
        t.setLocation(r.getLocation());
        t.setVisibility(r.getVisibility());
        t.setJoinType(r.getJoinType());
        t.setJoinQuestion(r.getJoinQuestion());
        t.setPasswordHash(r.getPasswordHash());
        t.setMaxMembers(r.getMaxMembers());
        t.setAnnouncement(r.getAnnouncement());
        t.setStatus(r.getStatus());
        t.setLikeCount(r.getLikeCount());
        t.setFavoriteCount(r.getFavoriteCount());
        t.setCreatedAt(r.getCreatedAt());
        t.setUpdatedAt(r.getUpdatedAt());
        return t;
    }
}
