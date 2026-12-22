package com.unilink.friend.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.chat.service.ConversationService;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.ratelimit.RateLimiter;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.friend.dto.CreateFriendRequestDto;
import com.unilink.friend.dto.FriendRequestDto;
import com.unilink.friend.entity.FriendRequest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.FriendRequestMapper;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.service.NotificationService;
import com.unilink.post.service.FeedCacheEvictor;
import com.unilink.recommend.service.RecommendCache;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

@Service
public class FriendService {

    private static final int MAX_MESSAGE_LENGTH = 100;
    private static final int DAILY_FRIEND_REQUEST_LIMIT = 30;
    private static final int MAX_FRIENDS = 500;

    private final FriendRequestMapper friendRequestMapper;
    private final FriendshipMapper friendshipMapper;
    private final RelationService relationService;
    private final UserService userService;
    private final UserCardAssembler userCardAssembler;
    private final ConversationService conversationService;
    private final NotificationService notificationService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final RateLimiter rateLimiter;
    private final FeedCacheEvictor feedCacheEvictor;
    private final RecommendCache recommendCache;

    public FriendService(FriendRequestMapper friendRequestMapper,
                         FriendshipMapper friendshipMapper,
                         RelationService relationService,
                         UserService userService,
                         UserCardAssembler userCardAssembler,
                         ConversationService conversationService,
                         NotificationService notificationService,
                         SensitiveWordFilter sensitiveWordFilter,
                         RateLimiter rateLimiter,
                         FeedCacheEvictor feedCacheEvictor,
                         RecommendCache recommendCache) {
        this.friendRequestMapper = friendRequestMapper;
        this.friendshipMapper = friendshipMapper;
        this.relationService = relationService;
        this.userService = userService;
        this.userCardAssembler = userCardAssembler;
        this.conversationService = conversationService;
        this.notificationService = notificationService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.rateLimiter = rateLimiter;
        this.feedCacheEvictor = feedCacheEvictor;
        this.recommendCache = recommendCache;
    }

    @Transactional
    public FriendRequestDto sendRequest(Long fromId, CreateFriendRequestDto req) {
        Long toUserId = req.toUserId();
        if (toUserId == null || toUserId.equals(fromId)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不能向自己发送好友申请");
        }
        if (!userService.isActiveUser(toUserId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        String message = req.message() == null ? "" : req.message().strip();
        if (message.length() > MAX_MESSAGE_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "验证语不能超过 100 字");
        }
        if (!message.isEmpty()) {
            sensitiveWordFilter.check(message);
        }
        if (relationService.areFriends(fromId, toUserId)) {
            throw new BusinessException(ErrorCode.ALREADY_FRIEND);
        }
        if (relationService.isBlockedEitherWay(fromId, toUserId)) {
            throw new BusinessException(ErrorCode.BLOCKED);
        }
        Long reversePending = friendRequestMapper.selectCount(new LambdaQueryWrapper<FriendRequest>()
                .eq(FriendRequest::getFromUserId, toUserId)
                .eq(FriendRequest::getToUserId, fromId)
                .eq(FriendRequest::getStatus, "PENDING"));
        if (reversePending != null && reversePending > 0) {
            throw new BusinessException(ErrorCode.REVERSE_PENDING);
        }
        FriendRequest existing = friendRequestMapper.selectOne(new LambdaQueryWrapper<FriendRequest>()
                .eq(FriendRequest::getFromUserId, fromId)
                .eq(FriendRequest::getToUserId, toUserId));
        if (existing != null && "PENDING".equals(existing.getStatus())) {
            throw new BusinessException(ErrorCode.REQUEST_PENDING);
        }
        rateLimiter.checkDailyUtc("friend-req", fromId, DAILY_FRIEND_REQUEST_LIMIT, ErrorCode.RATE_LIMITED);
        if (friendshipMapper.countByUserId(fromId) >= MAX_FRIENDS) {
            throw new BusinessException(ErrorCode.FRIEND_LIMIT, "你的好友数量已达上限（500）");
        }
        if (friendshipMapper.countByUserId(toUserId) >= MAX_FRIENDS) {
            throw new BusinessException(ErrorCode.FRIEND_LIMIT, "对方好友数量已达上限");
        }

        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);
        FriendRequest saved;
        if (existing != null) {
            friendRequestMapper.update(null, new LambdaUpdateWrapper<FriendRequest>()
                    .eq(FriendRequest::getId, existing.getId())
                    .set(FriendRequest::getMessage, message)
                    .set(FriendRequest::getStatus, "PENDING")
                    .set(FriendRequest::getCreatedAt, nowUtc)
                    .set(FriendRequest::getHandledAt, null));
            saved = friendRequestMapper.selectById(existing.getId());
        } else {
            saved = new FriendRequest();
            saved.setFromUserId(fromId);
            saved.setToUserId(toUserId);
            saved.setMessage(message);
            saved.setStatus("PENDING");
            saved.setCreatedAt(nowUtc);
            friendRequestMapper.insert(saved);
        }

        String actor = userService.getNickname(fromId);
        notificationService.create(toUserId, NotificationType.FRIEND_REQUEST, fromId,
                TargetType.FRIEND_REQUEST, saved.getId(), actor + " 请求加你为好友");
        recommendCache.evictBoth(fromId, toUserId);
        UserCard targetCard = userCardAssembler.assembleCard(toUserId);
        return toDto(saved, targetCard);
    }

    public PageResult<FriendRequestDto> listRequests(Long meId, String type, Integer page, Integer pageSize) {
        String normalized = (type == null || type.isBlank()) ? "received" : type.strip().toLowerCase(Locale.ROOT);
        if (!"received".equals(normalized) && !"sent".equals(normalized)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "type 参数仅支持 received 或 sent");
        }
        boolean received = "received".equals(normalized);
        Page<FriendRequest> p = PageUtils.of(page, pageSize);
        LambdaQueryWrapper<FriendRequest> qw = new LambdaQueryWrapper<FriendRequest>()
                .eq(received ? FriendRequest::getToUserId : FriendRequest::getFromUserId, meId)
                .orderByDesc(FriendRequest::getCreatedAt)
                .orderByDesc(FriendRequest::getId);
        IPage<FriendRequest> result = friendRequestMapper.selectPage(p, qw);
        List<FriendRequest> rows = result.getRecords();
        if (rows.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> peerIds = rows.stream()
                .map(r -> received ? r.getFromUserId() : r.getToUserId())
                .toList();
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(peerIds);
        List<FriendRequestDto> dtos = rows.stream()
                .map(r -> toDto(r, cardMap.get(received ? r.getFromUserId() : r.getToUserId())))
                .toList();
        return PageUtils.result(result, dtos);
    }

    @Transactional
    public void accept(Long meId, Long requestId) {
        FriendRequest req = friendRequestMapper.selectById(requestId);
        if (req == null || !meId.equals(req.getToUserId())) {
            throw new BusinessException(ErrorCode.FRIEND_REQUEST_NOT_FOUND);
        }
        Long fromId = req.getFromUserId();
        if (!userService.isActiveUser(fromId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (relationService.isBlockedEitherWay(meId, fromId)) {
            throw new BusinessException(ErrorCode.BLOCKED);
        }
        if (friendshipMapper.countByUserId(meId) >= MAX_FRIENDS || friendshipMapper.countByUserId(fromId) >= MAX_FRIENDS) {
            throw new BusinessException(ErrorCode.FRIEND_LIMIT);
        }
        int updated = friendRequestMapper.updateStatusIfPending(requestId, "ACCEPTED");
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该好友申请已被处理");
        }
        long a = Math.min(meId, fromId);
        long b = Math.max(meId, fromId);
        friendshipMapper.insertIgnore(a, b);
        conversationService.ensurePrivate(a, b);
        feedCacheEvictor.evict(meId);
        feedCacheEvictor.evict(fromId);
        recommendCache.evictBoth(meId, fromId);

        String actor = userService.getNickname(meId);
        notificationService.create(fromId, NotificationType.FRIEND_ACCEPTED, meId,
                TargetType.USER, meId, actor + " 同意了你的好友申请");
    }

    @Transactional
    public void reject(Long meId, Long requestId) {
        FriendRequest req = friendRequestMapper.selectById(requestId);
        if (req == null || !meId.equals(req.getToUserId())) {
            throw new BusinessException(ErrorCode.FRIEND_REQUEST_NOT_FOUND);
        }
        int updated = friendRequestMapper.updateStatusIfPending(requestId, "REJECTED");
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该好友申请已被处理");
        }
        recommendCache.evictBoth(meId, req.getFromUserId());
        String actor = userService.getNickname(meId);
        notificationService.create(req.getFromUserId(), NotificationType.FRIEND_REJECTED, meId,
                TargetType.FRIEND_REQUEST, requestId, actor + " 婉拒了你的好友申请");
    }

    @Transactional
    public void cancel(Long meId, Long requestId) {
        FriendRequest req = friendRequestMapper.selectById(requestId);
        if (req == null || !meId.equals(req.getFromUserId())) {
            throw new BusinessException(ErrorCode.FRIEND_REQUEST_NOT_FOUND);
        }
        int updated = friendRequestMapper.updateStatusIfPending(requestId, "CANCELLED");
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT, "该好友申请已无法撤回");
        }
        recommendCache.evictBoth(meId, req.getToUserId());
    }

    public List<UserCard> listFriends(Long meId) {
        List<Friendship> rows = friendshipMapper.selectList(new LambdaQueryWrapper<Friendship>()
                .and(w -> w.eq(Friendship::getUserAId, meId).or().eq(Friendship::getUserBId, meId))
                .orderByDesc(Friendship::getCreatedAt)
                .orderByDesc(Friendship::getId));
        if (rows.isEmpty()) {
            return List.of();
        }
        List<Long> friendIds = rows.stream()
                .map(r -> r.getUserAId().equals(meId) ? r.getUserBId() : r.getUserAId())
                .toList();
        Set<Long> activeIds = userService.filterActiveUserIds(friendIds);
        if (activeIds.isEmpty()) {
            return List.of();
        }
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(activeIds);
        List<UserCard> result = new ArrayList<>();
        for (Long id : friendIds) {
            UserCard card = cardMap.get(id);
            if (card != null && activeIds.contains(id)) {
                result.add(card);
            }
        }
        return result;
    }

    @Transactional
    public void deleteFriend(Long meId, Long targetId) {
        if (targetId == null || targetId.equals(meId)) {
            return;
        }
        long a = Math.min(meId, targetId);
        long b = Math.max(meId, targetId);
        friendshipMapper.delete(new LambdaQueryWrapper<Friendship>()
                .eq(Friendship::getUserAId, a)
                .eq(Friendship::getUserBId, b));
        feedCacheEvictor.evict(meId);
        feedCacheEvictor.evict(targetId);
        recommendCache.evictBoth(meId, targetId);
    }

    private static FriendRequestDto toDto(FriendRequest r, UserCard user) {
        return new FriendRequestDto(
                r.getId(),
                user,
                r.getFromUserId(),
                r.getToUserId(),
                r.getMessage(),
                r.getStatus(),
                r.getCreatedAt(),
                r.getHandledAt()
        );
    }
}
