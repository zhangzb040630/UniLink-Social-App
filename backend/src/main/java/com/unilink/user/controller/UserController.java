package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.UpdateEmailRequest;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.service.UserService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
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

    @PutMapping("/me/profile")
    public ApiResponse<MeResponse> updateProfile(@AuthenticationPrincipal AuthUser me,
                                                 @Valid @RequestBody UpdateProfileRequest req) {
        return ApiResponse.ok(userService.updateProfile(me.id(), req));
    }

    @PutMapping("/me/onboarding")
    public ApiResponse<MeResponse> completeOnboarding(@AuthenticationPrincipal AuthUser me,
                                                      @Valid @RequestBody OnboardingRequest req) {
        return ApiResponse.ok(userService.completeOnboarding(me.id(), req));
    }

    @PutMapping("/me/tags")
    public ApiResponse<MeResponse> updateTags(@AuthenticationPrincipal AuthUser me,
                                              @Valid @RequestBody UpdateTagsRequest req) {
        return ApiResponse.ok(userService.updateTags(me.id(), req));
    }

    @PutMapping("/me/password")
    public ApiResponse<Void> updatePassword(@AuthenticationPrincipal AuthUser me,
                                            @Valid @RequestBody ChangePasswordRequest req) {
        userService.updatePassword(me.id(), req);
        return ApiResponse.ok();
    }

    @PutMapping("/me/email")
    public ApiResponse<MeResponse> updateEmail(@AuthenticationPrincipal AuthUser me,
                                               @Valid @RequestBody UpdateEmailRequest req) {
        return ApiResponse.ok(userService.updateEmail(me.id(), req.email()));
    }
}
