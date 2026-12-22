package com.unilink.recommend.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.recommend.dto.RecommendResponse;
import com.unilink.recommend.service.RecommendService;
import com.unilink.security.AuthUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/recommendations")
public class RecommendController {

    private final RecommendService recommendService;

    public RecommendController(RecommendService recommendService) {
        this.recommendService = recommendService;
    }

    @GetMapping
    public ApiResponse<RecommendResponse> list(@AuthenticationPrincipal AuthUser me,
                                               @RequestParam(defaultValue = "false") boolean refresh) {
        return ApiResponse.ok(recommendService.getRecommendations(me.id(), refresh));
    }
}
