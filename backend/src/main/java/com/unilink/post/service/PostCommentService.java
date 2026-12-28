package com.unilink.post.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.ratelimit.RateLimiter;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.friend.service.RelationService;
import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.service.NotificationService;
import com.unilink.post.dto.AdminCommentSummary;
import com.unilink.post.dto.CommentDto;
import com.unilink.post.dto.CreateCommentRequest;
import com.unilink.post.dto.ReplyDto;
import com.unilink.post.entity.Post;
import com.unilink.post.entity.PostComment;
import com.unilink.post.mapper.PostCommentMapper;
import com.unilink.post.mapper.PostMapper;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class PostCommentService {

    private static final int MAX_COMMENT_LENGTH = 500;
    private static final int DAILY_COMMENT_LIMIT = 100;
    private static final int TOP_REPLY_LIMIT = 3;

    private final PostCommentMapper postCommentMapper;
    private final PostMapper postMapper;
    private final PostAccessService postAccessService;
    private final RelationService relationService;
    private final UserService userService;
    private final UserCardAssembler userCardAssembler;
    private final NotificationService notificationService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final RateLimiter rateLimiter;
    private final FeedCacheEvictor feedCacheEvictor;

    public PostCommentService(PostCommentMapper postCommentMapper,
                              PostMapper postMapper,
                              PostAccessService postAccessService,
                              RelationService relationService,
                              UserService userService,
                              UserCardAssembler userCardAssembler,
                              NotificationService notificationService,
                              SensitiveWordFilter sensitiveWordFilter,
                              RateLimiter rateLimiter,
                              FeedCacheEvictor feedCacheEvictor) {
        this.postCommentMapper = postCommentMapper;
        this.postMapper = postMapper;
        this.postAccessService = postAccessService;
        this.relationService = relationService;
        this.userService = userService;
        this.userCardAssembler = userCardAssembler;
        this.notificationService = notificationService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.rateLimiter = rateLimiter;
        this.feedCacheEvictor = feedCacheEvictor;
    }

    public PageResult<CommentDto> listComments(Long viewerId, Long postId, Integer page, Integer pageSize) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        Page<PostComment> p = PageUtils.of(page, pageSize);
        IPage<PostComment> result = postCommentMapper.selectVisibleRootComments(p, postId, viewerId);
        List<PostComment> roots = result.getRecords();
        if (roots.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> rootIds = roots.stream().map(PostComment::getId).toList();
        List<PostComment> allReplies = postCommentMapper.selectAllVisibleRepliesByRootIds(postId, rootIds, viewerId);
        Map<Long, List<PostComment>> repliesByRoot = new HashMap<>();
        for (PostComment reply : allReplies) {
            repliesByRoot.computeIfAbsent(reply.getRootId(), k -> new ArrayList<>()).add(reply);
        }

        Set<Long> userIds = new HashSet<>();
        for (PostComment root : roots) {
            userIds.add(root.getAuthorId());
        }
        for (List<PostComment> list : repliesByRoot.values()) {
            int limit = Math.min(TOP_REPLY_LIMIT, list.size());
            for (int i = 0; i < limit; i++) {
                PostComment r = list.get(i);
                userIds.add(r.getAuthorId());
                if (r.getReplyToUserId() != null) {
                    userIds.add(r.getReplyToUserId());
                }
            }
        }
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(userIds);
        boolean isPostAuthor = viewerId.equals(post.getAuthorId());

        List<CommentDto> dtos = new ArrayList<>(roots.size());
        for (PostComment root : roots) {
            List<PostComment> replies = repliesByRoot.getOrDefault(root.getId(), List.of());
            List<ReplyDto> topReplies = replies.stream()
                    .limit(TOP_REPLY_LIMIT)
                    .map(r -> toReplyDto(r, cardMap, viewerId, isPostAuthor))
                    .toList();
            dtos.add(new CommentDto(
                    root.getId(),
                    root.getPostId(),
                    null,
                    cardMap.get(root.getAuthorId()),
                    null,
                    null,
                    root.getContent(),
                    root.getCreatedAt(),
                    isPostAuthor || viewerId.equals(root.getAuthorId()),
                    replies.size(),
                    topReplies
            ));
        }
        return PageUtils.result(result, dtos);
    }

    public PageResult<ReplyDto> listReplies(Long viewerId, Long postId, Long rootId, Integer page, Integer pageSize) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        PostComment root = postCommentMapper.selectById(rootId);
        if (root == null
                || Boolean.TRUE.equals(root.getDeleted())
                || !postId.equals(root.getPostId())
                || root.getRootId() != null
                || !userService.isActiveUser(root.getAuthorId())
                || (!viewerId.equals(root.getAuthorId()) && relationService.isBlockedEitherWay(viewerId, root.getAuthorId()))) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        Page<PostComment> p = PageUtils.of(page, pageSize);
        IPage<PostComment> result = postCommentMapper.selectVisibleReplies(p, postId, rootId, viewerId);
        List<PostComment> replies = result.getRecords();
        if (replies.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        Set<Long> userIds = new HashSet<>();
        for (PostComment r : replies) {
            userIds.add(r.getAuthorId());
            if (r.getReplyToUserId() != null) {
                userIds.add(r.getReplyToUserId());
            }
        }
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(userIds);
        boolean isPostAuthor = viewerId.equals(post.getAuthorId());
        List<ReplyDto> dtos = replies.stream()
                .map(r -> toReplyDto(r, cardMap, viewerId, isPostAuthor))
                .toList();
        return PageUtils.result(result, dtos);
    }

    @Transactional
    public CommentDto create(Long viewerId, Long postId, CreateCommentRequest req) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        rateLimiter.checkDailyUtc("comment", viewerId, DAILY_COMMENT_LIMIT, ErrorCode.DAILY_LIMIT);

        String content = req.content() == null ? "" : req.content().strip();
        if (content.isEmpty() || content.length() > MAX_COMMENT_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "评论内容需为 1-500 字");
        }
        sensitiveWordFilter.check(content);

        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);
        PostComment comment = new PostComment();
        comment.setPostId(postId);
        comment.setAuthorId(viewerId);
        comment.setContent(content);
        comment.setDeleted(false);
        comment.setCreatedAt(nowUtc);

        String actorNickname = userService.getNickname(viewerId);
        Long replyToUserId = null;
        if (req.rootId() == null) {
            if (req.replyToUserId() != null) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "一级评论不能指定回复对象");
            }
            postCommentMapper.insert(comment);
            postMapper.incrementCommentCount(postId);
            notificationService.create(post.getAuthorId(), NotificationType.POST_COMMENT, viewerId,
                    TargetType.POST, postId, actorNickname + " 评论了你的动态");
        } else {
            PostComment root = postCommentMapper.selectById(req.rootId());
            if (root == null || Boolean.TRUE.equals(root.getDeleted())) {
                throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
            }
            if (!postId.equals(root.getPostId()) || root.getRootId() != null) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "根评论不属于该动态或不是一级评论");
            }
            if (!userService.isActiveUser(root.getAuthorId())
                    || (!viewerId.equals(root.getAuthorId()) && relationService.isBlockedEitherWay(viewerId, root.getAuthorId()))) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "无法回复该评论");
            }
            replyToUserId = req.replyToUserId() == null ? root.getAuthorId() : req.replyToUserId();
            if (req.replyToUserId() != null && !replyToUserId.equals(root.getAuthorId())) {
                Long matchCount = postCommentMapper.selectCount(new LambdaQueryWrapper<PostComment>()
                        .eq(PostComment::getPostId, postId)
                        .eq(PostComment::getRootId, root.getId())
                        .eq(PostComment::getAuthorId, replyToUserId)
                        .eq(PostComment::getDeleted, false));
                if (matchCount == null || matchCount == 0) {
                    throw new BusinessException(ErrorCode.BAD_REQUEST, "回复对象不在当前评论串中");
                }
            }
            if (!userService.isActiveUser(replyToUserId)
                    || (!viewerId.equals(replyToUserId) && relationService.isBlockedEitherWay(viewerId, replyToUserId))) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "无法回复该用户");
            }
            comment.setRootId(root.getId());
            comment.setReplyToUserId(replyToUserId);
            postCommentMapper.insert(comment);
            postMapper.incrementCommentCount(postId);
            notificationService.create(replyToUserId, NotificationType.POST_REPLY, viewerId,
                    TargetType.POST, postId, actorNickname + " 回复了你的评论");
        }
        refreshCachedCommentCount(postId);

        UserCard author = userCardAssembler.assembleCard(viewerId);
        String replyToNickname = replyToUserId == null ? null : userService.getNickname(replyToUserId);
        return new CommentDto(
                comment.getId(),
                comment.getPostId(),
                comment.getRootId(),
                author,
                replyToUserId,
                replyToNickname,
                comment.getContent(),
                comment.getCreatedAt(),
                true,
                0,
                List.of()
        );
    }

    @Transactional
    public void delete(Long viewerId, Long postId, Long commentId) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        PostComment comment = postCommentMapper.selectById(commentId);
        if (comment == null || !postId.equals(comment.getPostId())) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        boolean isCommentAuthor = viewerId.equals(comment.getAuthorId());
        boolean isPostAuthor = viewerId.equals(post.getAuthorId());
        if (!isCommentAuthor && !isPostAuthor) {
            throw new BusinessException(ErrorCode.FORBIDDEN, "无权删除该评论");
        }
        if (Boolean.TRUE.equals(comment.getDeleted())) {
            return;
        }
        int affected;
        if (comment.getRootId() == null) {
            int rootDeleted = postCommentMapper.softDeleteByIdIfActive(commentId);
            int repliesDeleted = postCommentMapper.softDeleteRepliesByRootId(commentId);
            affected = rootDeleted + repliesDeleted;
        } else {
            affected = postCommentMapper.softDeleteByIdIfActive(commentId);
        }
        if (affected > 0) {
            postMapper.decrementCommentCount(postId, affected);
            refreshCachedCommentCount(postId);
        }
    }

    public void requireReportableComment(Long commentId, Long reporterId) {
        if (commentId == null) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        PostComment comment = postCommentMapper.selectById(commentId);
        if (comment == null || Boolean.TRUE.equals(comment.getDeleted())) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        try {
            postAccessService.requireVisiblePost(comment.getPostId(), reporterId);
        } catch (BusinessException e) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        if (!userService.isActiveUser(comment.getAuthorId())
                || (!reporterId.equals(comment.getAuthorId())
                && relationService.isBlockedEitherWay(reporterId, comment.getAuthorId()))) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        if (comment.getRootId() != null) {
            PostComment root = postCommentMapper.selectById(comment.getRootId());
            if (root == null
                    || Boolean.TRUE.equals(root.getDeleted())
                    || !userService.isActiveUser(root.getAuthorId())
                    || (!reporterId.equals(root.getAuthorId())
                    && relationService.isBlockedEitherWay(reporterId, root.getAuthorId()))) {
                throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
            }
        }
    }

    public AdminCommentSummary getAdminCommentSummary(Long commentId) {
        if (commentId == null) {
            return null;
        }
        PostComment comment = postCommentMapper.selectById(commentId);
        if (comment == null) {
            return null;
        }
        return new AdminCommentSummary(
                comment.getId(), comment.getPostId(), comment.getAuthorId(),
                comment.getContent(), Boolean.TRUE.equals(comment.getDeleted()));
    }

    public Map<Long, AdminCommentSummary> getAdminCommentSummaryMap(Collection<Long> commentIds) {
        if (commentIds == null || commentIds.isEmpty()) {
            return Map.of();
        }
        Set<Long> uniqueIds = commentIds.stream().filter(id -> id != null).collect(Collectors.toCollection(LinkedHashSet::new));
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        return postCommentMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(
                        PostComment::getId,
                        c -> new AdminCommentSummary(
                                c.getId(), c.getPostId(), c.getAuthorId(),
                                c.getContent(), Boolean.TRUE.equals(c.getDeleted()))
                ));
    }

    @Transactional
    public Long deleteByAdmin(Long commentId) {
        PostComment comment = postCommentMapper.selectById(commentId);
        if (comment == null) {
            throw new BusinessException(ErrorCode.COMMENT_NOT_FOUND);
        }
        if (!Boolean.TRUE.equals(comment.getDeleted())) {
            int affected;
            if (comment.getRootId() == null) {
                int rootDeleted = postCommentMapper.softDeleteByIdIfActive(commentId);
                int repliesDeleted = postCommentMapper.softDeleteRepliesByRootId(commentId);
                affected = rootDeleted + repliesDeleted;
            } else {
                affected = postCommentMapper.softDeleteByIdIfActive(commentId);
            }
            if (affected > 0) {
                postMapper.decrementCommentCount(comment.getPostId(), affected);
                refreshCachedCommentCount(comment.getPostId());
            }
        }
        return comment.getAuthorId();
    }

    private void refreshCachedCommentCount(Long postId) {
        Post latest = postMapper.selectById(postId);
        if (latest != null) {
            int count = latest.getCommentCount() == null ? 0 : latest.getCommentCount();
            feedCacheEvictor.updatePostCommentCount(postId, count);
        }
    }

    private ReplyDto toReplyDto(PostComment r, Map<Long, UserCard> cardMap, Long viewerId, boolean isPostAuthor) {
        UserCard replyTo = r.getReplyToUserId() == null ? null : cardMap.get(r.getReplyToUserId());
        return new ReplyDto(
                r.getId(),
                r.getPostId(),
                r.getRootId(),
                cardMap.get(r.getAuthorId()),
                r.getReplyToUserId(),
                replyTo == null ? null : replyTo.nickname(),
                r.getContent(),
                r.getCreatedAt(),
                isPostAuthor || viewerId.equals(r.getAuthorId())
        );
    }
}
