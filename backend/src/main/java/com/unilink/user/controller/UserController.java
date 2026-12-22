package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.service.UserService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/me")
    public ApiResponse<MeResponse> me(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(userService.getMe(me.id()));
    }
}
