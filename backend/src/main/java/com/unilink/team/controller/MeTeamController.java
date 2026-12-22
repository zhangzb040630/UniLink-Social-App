package com.unilink.team.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.team.dto.TeamCard;
import com.unilink.team.service.TeamQueryService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
public class MeTeamController {

    private final TeamQueryService teamQueryService;

    public MeTeamController(TeamQueryService teamQueryService) {
        this.teamQueryService = teamQueryService;
    }

    @GetMapping("/liked/teams")
    public ApiResponse<PageResult<TeamCard>> likedTeams(@AuthenticationPrincipal AuthUser me,
                                                        @RequestParam(required = false) Integer page,
                                                        @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.listLikedTeams(me.id(), page, pageSize));
    }

    @GetMapping("/favorites/teams")
    public ApiResponse<PageResult<TeamCard>> favoritedTeams(@AuthenticationPrincipal AuthUser me,
                                                            @RequestParam(required = false) Integer page,
                                                            @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.listFavoritedTeams(me.id(), page, pageSize));
    }
}
