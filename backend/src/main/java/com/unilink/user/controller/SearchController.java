package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.team.dto.TeamCard;
import com.unilink.team.service.TeamQueryService;
import com.unilink.user.dto.SearchTagItem;
import com.unilink.user.dto.SearchUserItem;
import com.unilink.user.service.UserQueryService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/search")
public class SearchController {

    private final UserQueryService userQueryService;
    private final TeamQueryService teamQueryService;

    public SearchController(UserQueryService userQueryService, TeamQueryService teamQueryService) {
        this.userQueryService = userQueryService;
        this.teamQueryService = teamQueryService;
    }

    @GetMapping("/users")
    public ApiResponse<PageResult<SearchUserItem>> users(@AuthenticationPrincipal AuthUser me,
                                                         @RequestParam String keyword,
                                                         @RequestParam(required = false) Integer page,
                                                         @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(userQueryService.searchUsers(me.id(), keyword, page, pageSize));
    }

    @GetMapping("/teams")
    public ApiResponse<PageResult<TeamCard>> teams(@AuthenticationPrincipal AuthUser me,
                                                   @RequestParam String keyword,
                                                   @RequestParam(required = false) Integer page,
                                                   @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(teamQueryService.searchTeams(me.id(), keyword, page, pageSize));
    }

    @GetMapping("/tags")
    public ApiResponse<List<SearchTagItem>> tags(@RequestParam String keyword) {
        return ApiResponse.ok(userQueryService.searchTags(keyword));
    }
}
