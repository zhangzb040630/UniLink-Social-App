package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.ProfileSearchRequest;
import com.unilink.user.dto.UserCard;
import com.unilink.user.dto.UserHomeResponse;
import com.unilink.user.service.UserQueryService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
public class PublicUserController {

    private final UserQueryService userQueryService;

    public PublicUserController(UserQueryService userQueryService) {
        this.userQueryService = userQueryService;
    }

    @GetMapping("/api/plaza/profiles")
    public ApiResponse<PageResult<UserCard>> plazaProfiles(
            @AuthenticationPrincipal AuthUser me,
            @RequestParam(required = false) List<Long> tagIds,
            @RequestParam(required = false) String gender,
            @RequestParam(required = false) Integer ageMin,
            @RequestParam(required = false) Integer ageMax,
            @RequestParam(required = false) String city,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer page,
            @RequestParam(required = false) Integer pageSize) {
        ProfileSearchRequest req = new ProfileSearchRequest(
                tagIds, gender, ageMin, ageMax, city, keyword, page, pageSize);
        return ApiResponse.ok(userQueryService.searchPlaza(me.id(), req));
    }

    @GetMapping("/api/users/{id:\\d+}")
    public ApiResponse<UserHomeResponse> userHome(
            @AuthenticationPrincipal AuthUser me,
            @PathVariable Long id,
            @RequestParam(required = false) Integer page) {
        return ApiResponse.ok(userQueryService.getUserHome(me.id(), id, page));
    }

    @GetMapping("/api/users/online")
    public ApiResponse<Map<Long, Boolean>> online(@RequestParam(required = false) List<Long> ids) {
        return ApiResponse.ok(userQueryService.getOnlineStatus(ids));
    }
}
