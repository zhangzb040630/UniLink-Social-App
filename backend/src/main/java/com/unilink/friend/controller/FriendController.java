package com.unilink.friend.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.common.api.PageResult;
import com.unilink.friend.dto.BlockItemDto;
import com.unilink.friend.dto.CreateFriendRequestDto;
import com.unilink.friend.dto.FriendRequestDto;
import com.unilink.friend.service.BlockService;
import com.unilink.friend.service.FriendService;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.UserCard;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
public class FriendController {

    private final FriendService friendService;
    private final BlockService blockService;

    public FriendController(FriendService friendService, BlockService blockService) {
        this.friendService = friendService;
        this.blockService = blockService;
    }

    @PostMapping("/api/friends/requests")
    public ApiResponse<FriendRequestDto> sendRequest(@AuthenticationPrincipal AuthUser me,
                                                     @RequestBody CreateFriendRequestDto req) {
        return ApiResponse.ok(friendService.sendRequest(me.id(), req));
    }

    @GetMapping("/api/friends/requests")
    public ApiResponse<PageResult<FriendRequestDto>> listRequests(@AuthenticationPrincipal AuthUser me,
                                                                  @RequestParam(required = false) String type,
                                                                  @RequestParam(required = false) Integer page,
                                                                  @RequestParam(required = false) Integer pageSize) {
        return ApiResponse.ok(friendService.listRequests(me.id(), type, page, pageSize));
    }

    @PostMapping("/api/friends/requests/{id}/accept")
    public ApiResponse<Void> accept(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        friendService.accept(me.id(), id);
        return ApiResponse.ok();
    }

    @PostMapping("/api/friends/requests/{id}/reject")
    public ApiResponse<Void> reject(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        friendService.reject(me.id(), id);
        return ApiResponse.ok();
    }

    @PostMapping("/api/friends/requests/{id}/cancel")
    public ApiResponse<Void> cancel(@AuthenticationPrincipal AuthUser me, @PathVariable Long id) {
        friendService.cancel(me.id(), id);
        return ApiResponse.ok();
    }

    @GetMapping("/api/friends")
    public ApiResponse<List<UserCard>> listFriends(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(friendService.listFriends(me.id()));
    }

    @DeleteMapping("/api/friends/{userId}")
    public ApiResponse<Void> deleteFriend(@AuthenticationPrincipal AuthUser me, @PathVariable Long userId) {
        friendService.deleteFriend(me.id(), userId);
        return ApiResponse.ok();
    }

    @PostMapping("/api/blocks/{userId}")
    public ApiResponse<Void> block(@AuthenticationPrincipal AuthUser me, @PathVariable Long userId) {
        blockService.block(me.id(), userId);
        return ApiResponse.ok();
    }

    @DeleteMapping("/api/blocks/{userId}")
    public ApiResponse<Void> unblock(@AuthenticationPrincipal AuthUser me, @PathVariable Long userId) {
        blockService.unblock(me.id(), userId);
        return ApiResponse.ok();
    }

    @GetMapping("/api/blocks")
    public ApiResponse<List<BlockItemDto>> listBlocks(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(blockService.listBlocks(me.id()));
    }
}
