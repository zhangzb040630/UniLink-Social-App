package com.unilink.friend.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.dto.BlockItemDto;
import com.unilink.friend.entity.Block;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.BlockMapper;
import com.unilink.friend.mapper.FriendRequestMapper;
import com.unilink.friend.mapper.FriendshipMapper;
import com.unilink.post.service.FeedCacheEvictor;
import com.unilink.recommend.service.RecommendCache;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
public class BlockService {

    private final BlockMapper blockMapper;
    private final FriendshipMapper friendshipMapper;
    private final FriendRequestMapper friendRequestMapper;
    private final UserService userService;
    private final UserCardAssembler userCardAssembler;
    private final FeedCacheEvictor feedCacheEvictor;
    private final RecommendCache recommendCache;

    public BlockService(BlockMapper blockMapper,
                        FriendshipMapper friendshipMapper,
                        FriendRequestMapper friendRequestMapper,
                        UserService userService,
                        UserCardAssembler userCardAssembler,
                        FeedCacheEvictor feedCacheEvictor,
                        RecommendCache recommendCache) {
        this.blockMapper = blockMapper;
        this.friendshipMapper = friendshipMapper;
        this.friendRequestMapper = friendRequestMapper;
        this.userService = userService;
        this.userCardAssembler = userCardAssembler;
        this.feedCacheEvictor = feedCacheEvictor;
        this.recommendCache = recommendCache;
    }

    @Transactional
    public void block(Long meId, Long targetId) {
        if (targetId == null || targetId.equals(meId)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不能拉黑自己");
        }
        if (!userService.isActiveUser(targetId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        blockMapper.insertIgnore(meId, targetId);
        long a = Math.min(meId, targetId);
        long b = Math.max(meId, targetId);
        friendshipMapper.delete(new LambdaQueryWrapper<Friendship>()
                .eq(Friendship::getUserAId, a)
                .eq(Friendship::getUserBId, b));
        friendRequestMapper.cancelPendingBetween(meId, targetId);
        feedCacheEvictor.evict(meId);
        feedCacheEvictor.evict(targetId);
        recommendCache.evictBoth(meId, targetId);
    }

    @Transactional
    public void unblock(Long meId, Long targetId) {
        if (targetId == null) {
            return;
        }
        blockMapper.delete(new LambdaQueryWrapper<Block>()
                .eq(Block::getBlockerId, meId)
                .eq(Block::getBlockedId, targetId));
        feedCacheEvictor.evict(meId);
        feedCacheEvictor.evict(targetId);
        recommendCache.evictBoth(meId, targetId);
    }

    public List<BlockItemDto> listBlocks(Long meId) {
        List<Block> rows = blockMapper.selectList(new LambdaQueryWrapper<Block>()
                .eq(Block::getBlockerId, meId)
                .orderByDesc(Block::getCreatedAt));
        if (rows.isEmpty()) {
            return List.of();
        }
        List<Long> blockedIds = rows.stream().map(Block::getBlockedId).toList();
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(blockedIds);
        List<BlockItemDto> result = new ArrayList<>(rows.size());
        for (Block row : rows) {
            UserCard card = cardMap.get(row.getBlockedId());
            if (card != null) {
                result.add(new BlockItemDto(card, row.getCreatedAt()));
            }
        }
        return result;
    }
}
