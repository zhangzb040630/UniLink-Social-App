package com.unilink.post.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.service.RelationService;
import com.unilink.post.PostVisibility;
import com.unilink.post.entity.Post;
import com.unilink.post.entity.PostVisibleUser;
import com.unilink.post.mapper.PostMapper;
import com.unilink.post.mapper.PostVisibleUserMapper;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.ZoneOffset;

@Service
public class PostAccessService {

    private final PostMapper postMapper;
    private final PostVisibleUserMapper postVisibleUserMapper;
    private final RelationService relationService;
    private final UserService userService;

    public PostAccessService(PostMapper postMapper,
                             PostVisibleUserMapper postVisibleUserMapper,
                             RelationService relationService,
                             UserService userService) {
        this.postMapper = postMapper;
        this.postVisibleUserMapper = postVisibleUserMapper;
        this.relationService = relationService;
        this.userService = userService;
    }

    public static boolean canView(Post post, Long viewerId, boolean viewerIsFriend,
                                  boolean inPartialList, boolean blocked) {
        return canView(post, viewerId, true, viewerIsFriend, inPartialList, blocked, LocalDateTime.now(ZoneOffset.UTC));
    }

    public static boolean canView(Post post, Long viewerId, boolean authorActive, boolean viewerIsFriend,
                                  boolean inPartialList, boolean blocked, LocalDateTime nowUtc) {
        if (post == null || Boolean.TRUE.equals(post.getDeleted())) {
            return false;
        }
        if (!authorActive) {
            return false;
        }
        if (viewerId != null && viewerId.equals(post.getAuthorId())) {
            return true;
        }
        if (blocked) {
            return false;
        }
        if (post.getExpiresAt() != null && !post.getExpiresAt().isAfter(nowUtc)) {
            return false;
        }
        PostVisibility visibility;
        try {
            visibility = PostVisibility.valueOf(post.getVisibility());
        } catch (Exception e) {
            return false;
        }
        return switch (visibility) {
            case PUBLIC -> true;
            case FRIENDS -> viewerIsFriend;
            case PARTIAL -> inPartialList && viewerIsFriend;
            case PRIVATE -> false;
        };
    }

    public Post requireVisiblePost(Long postId, Long viewerId) {
        if (postId == null) {
            throw new BusinessException(ErrorCode.POST_INVISIBLE);
        }
        Post post = postMapper.selectById(postId);
        if (post == null || Boolean.TRUE.equals(post.getDeleted())) {
            throw new BusinessException(ErrorCode.POST_INVISIBLE);
        }
        boolean authorActive = userService.isActiveUser(post.getAuthorId());
        if (!authorActive) {
            throw new BusinessException(ErrorCode.POST_INVISIBLE);
        }
        if (viewerId != null && viewerId.equals(post.getAuthorId())) {
            return post;
        }
        boolean blocked = relationService.isBlockedEitherWay(viewerId, post.getAuthorId());
        boolean isFriend = false;
        boolean inPartialList = false;
        if (!blocked) {
            if (PostVisibility.FRIENDS.name().equals(post.getVisibility())) {
                isFriend = relationService.areFriends(viewerId, post.getAuthorId());
            } else if (PostVisibility.PARTIAL.name().equals(post.getVisibility())) {
                isFriend = relationService.areFriends(viewerId, post.getAuthorId());
                if (isFriend) {
                    Long count = postVisibleUserMapper.selectCount(new LambdaQueryWrapper<PostVisibleUser>()
                            .eq(PostVisibleUser::getPostId, postId)
                            .eq(PostVisibleUser::getUserId, viewerId));
                    inPartialList = count != null && count > 0;
                }
            }
        }
        if (!canView(post, viewerId, authorActive, isFriend, inPartialList, blocked, LocalDateTime.now(ZoneOffset.UTC))) {
            throw new BusinessException(ErrorCode.POST_INVISIBLE);
        }
        return post;
    }
}
