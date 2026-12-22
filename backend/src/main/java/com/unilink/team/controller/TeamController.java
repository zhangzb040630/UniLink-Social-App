package com.unilink.team.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.team.dto.CreateJoinRequestDto;
import com.unilink.team.dto.CreateTeamRequest;
import com.unilink.team.dto.JoinTeamRequest;
import com.unilink.team.dto.TeamCard;
import com.unilink.team.dto.TeamDetail;
import com.unilink.team.dto.TeamFavoriteResponse;
import com.unilink.team.dto.TeamJoinRequestDto;
import com.unilink.team.dto.TeamLikeResponse;
import com.unilink.team.dto.UpdateAnnouncementRequest;
import com.unilink.team.dto.UpdateTeamRequest;
import com.unilink.team.service.TeamQueryService;
import com.unilink.team.service.TeamService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/teams")
public class TeamController {

    private final TeamService teamService;
    private final TeamQueryService teamQueryService;

    public TeamController(TeamService teamService, TeamQueryService teamQueryService) {
        this.teamService = teamService;
        this.teamQueryService = teamQueryService;
    }

    @PostMapping
    public ApiResponse<TeamDetail> create(@AuthenticationPrincipal AuthUser me,
                                          @RequestBody CreateTeamRequest req) {
        return ApiResponse.ok(teamService.create(me.id(), req));
    }

    @PutMapping("/{id}")
    public ApiResponse<TeamDetail> update(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id,
                                          @RequestBody UpdateTeamRequest req) {
        return ApiResponse.ok(teamService.update(me.id(), id, req));
    }

    @GetMapping
    public ApiResponse<PageResult<TeamCard>> list(@AuthenticationPrincipal AuthUser me,
                                                  @RequestParam(required = false) Integer page,
                                                  @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.listTeams(me.id(), page, pageSize));
    }

    @GetMapping("/search")
    public ApiResponse<PageResult<TeamCard>> search(@AuthenticationPrincipal AuthUser me,
                                                    @RequestParam String keyword,
                                                    @RequestParam(required = false) Integer page,
                                                    @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.searchTeams(me.id(), keyword, page, pageSize));
    }

    @GetMapping("/mine")
    public ApiResponse<PageResult<TeamCard>> mine(@AuthenticationPrincipal AuthUser me,
                                                  @RequestParam(required = false) String role,
                                                  @RequestParam(required = false) Integer page,
                                                  @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.listMyTeams(me.id(), role, page, pageSize));
    }

    @GetMapping("/{id:\\d+}")
    public ApiResponse<TeamDetail> detail(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id) {
        return ApiResponse.ok(teamQueryService.getDetail(me.id(), id));
    }

    @PutMapping("/{id}/announcement")
    public ApiResponse<TeamDetail> updateAnnouncement(@AuthenticationPrincipal AuthUser me,
                                                      @PathVariable Long id,
                                                      @RequestBody UpdateAnnouncementRequest req) {
        return ApiResponse.ok(teamService.updateAnnouncement(me.id(), id, req.announcement()));
    }

    @PostMapping("/{id}/join")
    public ApiResponse<TeamDetail> join(@AuthenticationPrincipal AuthUser me,
                                        @PathVariable Long id,
                                        @RequestBody(required = false) JoinTeamRequest req) {
        return ApiResponse.ok(teamService.join(me.id(), id, req));
    }

    @PostMapping("/{id}/join-requests")
    public ApiResponse<TeamJoinRequestDto> createJoinRequest(@AuthenticationPrincipal AuthUser me,
                                                             @PathVariable Long id,
                                                             @RequestBody CreateJoinRequestDto req) {
        return ApiResponse.ok(teamService.createJoinRequest(me.id(), id, req.answer()));
    }

    @DeleteMapping("/{id}/join-requests/{reqId}")
    public ApiResponse<Void> cancelJoinRequest(@AuthenticationPrincipal AuthUser me,
                                               @PathVariable Long id,
                                               @PathVariable Long reqId) {
        teamService.cancelJoinRequest(me.id(), id, reqId);
        return ApiResponse.ok();
    }

    @GetMapping("/{id}/join-requests")
    public ApiResponse<PageResult<TeamJoinRequestDto>> listJoinRequests(@AuthenticationPrincipal AuthUser me,
                                                                        @PathVariable Long id,
                                                                        @RequestParam(required = false) String status,
                                                                        @RequestParam(required = false) Integer page,
                                                                        @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamService.listJoinRequests(me.id(), id, status, page, pageSize));
    }

    @PostMapping("/{id}/join-requests/{reqId}/approve")
    public ApiResponse<Void> approveJoinRequest(@AuthenticationPrincipal AuthUser me,
                                                @PathVariable Long id,
                                                @PathVariable Long reqId) {
        teamService.approveJoinRequest(me.id(), id, reqId);
        return ApiResponse.ok();
    }

    @PostMapping("/{id}/join-requests/{reqId}/reject")
    public ApiResponse<Void> rejectJoinRequest(@AuthenticationPrincipal AuthUser me,
                                               @PathVariable Long id,
                                               @PathVariable Long reqId) {
        teamService.rejectJoinRequest(me.id(), id, reqId);
        return ApiResponse.ok();
    }

    @DeleteMapping("/{id}/members/me")
    public ApiResponse<Void> leave(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        teamService.leave(me.id(), id);
        return ApiResponse.ok();
    }

    @DeleteMapping("/{id}/members/{userId:\\d+}")
    public ApiResponse<Void> removeMember(@AuthenticationPrincipal AuthUser me,
                                          @PathVariable Long id,
                                          @PathVariable Long userId) {
        teamService.removeMember(me.id(), id, userId);
        return ApiResponse.ok();
    }

    @PostMapping("/{id}/dissolve")
    public ApiResponse<Void> dissolve(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        teamService.dissolve(me.id(), id);
        return ApiResponse.ok();
    }

    @PostMapping("/{id}/like")
    public ApiResponse<TeamLikeResponse> like(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        return ApiResponse.ok(teamService.like(me.id(), id));
    }

    @DeleteMapping("/{id}/like")
    public ApiResponse<TeamLikeResponse> unlike(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        return ApiResponse.ok(teamService.unlike(me.id(), id));
    }

    @PostMapping("/{id}/favorite")
    public ApiResponse<TeamFavoriteResponse> favorite(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        return ApiResponse.ok(teamService.favorite(me.id(), id));
    }

    @DeleteMapping("/{id}/favorite")
    public ApiResponse<TeamFavoriteResponse> unfavorite(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        return ApiResponse.ok(teamService.unfavorite(me.id(), id));
    }
}
