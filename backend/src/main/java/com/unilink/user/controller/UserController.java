package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.file.FileStorageService;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.UpdateEmailRequest;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.service.UserService;
import jakarta.validation.Valid;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;
    private final FileStorageService fileStorageService;

    public UserController(UserService userService, FileStorageService fileStorageService) {
        this.userService = userService;
        this.fileStorageService = fileStorageService;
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

    @PostMapping(value = "/me/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<MeResponse> updateAvatar(@AuthenticationPrincipal AuthUser me,
                                                @RequestParam("file") MultipartFile file) {
        String url = fileStorageService.store(file, "avatar");
        return ApiResponse.ok(userService.updateAvatar(me.id(), url));
    }

    @PostMapping(value = "/me/cover", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<MeResponse> updateCover(@AuthenticationPrincipal AuthUser me,
                                               @RequestParam("file") MultipartFile file) {
        String url = fileStorageService.store(file, "profile-cover");
        return ApiResponse.ok(userService.updateCover(me.id(), url));
    }
}
