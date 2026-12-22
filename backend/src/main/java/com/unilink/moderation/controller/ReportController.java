package com.unilink.moderation.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.moderation.dto.CreateReportRequest;
import com.unilink.moderation.dto.ReportSubmitResponse;
import com.unilink.moderation.service.ReportService;
import com.unilink.security.AuthUser;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/reports")
@Tag(name = "举报")
public class ReportController {

    private final ReportService reportService;

    public ReportController(ReportService reportService) {
        this.reportService = reportService;
    }

    @PostMapping
    @Operation(summary = "提交举报")
    public ApiResponse<ReportSubmitResponse> submit(@AuthenticationPrincipal AuthUser me,
                                                    @Valid @RequestBody CreateReportRequest req) {
        return ApiResponse.ok(reportService.submit(me.id(), req));
    }
}
