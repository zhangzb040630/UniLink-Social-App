package com.unilink.team.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.team.dto.CreateTeamRequest;
import com.unilink.team.dto.TeamCard;
import com.unilink.team.dto.TeamDetail;
import com.unilink.team.dto.UpdateAnnouncementRequest;
import com.unilink.team.dto.UpdateTeamRequest;
import com.unilink.team.service.TeamQueryService;
import com.unilink.team.service.TeamService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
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
}
