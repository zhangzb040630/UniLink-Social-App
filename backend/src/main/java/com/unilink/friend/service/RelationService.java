package com.unilink.friend.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.friend.dto.UserRelation;
import com.unilink.friend.entity.Block;
import com.unilink.friend.entity.FriendRequest;
import com.unilink.friend.entity.Friendship;
import com.unilink.friend.mapper.BlockMapper;
import com.unilink.friend.mapper.FriendRequestMapper;
import com.unilink.friend.mapper.FriendshipMapper;
import org.springframework.stereotype.Service;

import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
public class RelationService {

    private final FriendshipMapper friendshipMapper;
    private final BlockMapper blockMapper;
    private final FriendRequestMapper friendRequestMapper;

    public RelationService(FriendshipMapper friendshipMapper,
                           BlockMapper blockMapper,
                           FriendRequestMapper friendRequestMapper) {
        this.friendshipMapper = friendshipMapper;
        this.blockMapper = blockMapper;
        this.friendRequestMapper = friendRequestMapper;
    }

    public boolean areFriends(Long u1, Long u2) {
        if (u1 == null || u2 == null || u1.equals(u2)) {
            return false;
        }
        long a = Math.min(u1, u2);
        long b = Math.max(u1, u2);
        Long count = friendshipMapper.selectCount(new LambdaQueryWrapper<Friendship>()
                .eq(Friendship::getUserAId, a)
                .eq(Friendship::getUserBId, b));
        return count != null && count > 0;
    }

    public Set<Long> retainFriends(Long userId, Collection<Long> candidateIds) {
        if (userId == null || candidateIds == null || candidateIds.isEmpty()) {
            return Set.of();
        }
        Set<Long> filtered = new HashSet<>();
        for (Long id : candidateIds) {
            if (id != null && !id.equals(userId)) {
                filtered.add(id);
            }
        }
        if (filtered.isEmpty()) {
            return Set.of();
        }
        List<Friendship> rows = friendshipMapper.selectList(new LambdaQueryWrapper<Friendship>()
                .and(w -> w
                        .and(x -> x.eq(Friendship::getUserAId, userId).in(Friendship::getUserBId, filtered))
                        .or(x -> x.eq(Friendship::getUserBId, userId).in(Friendship::getUserAId, filtered))));
        Set<Long> result = new HashSet<>();
        for (Friendship row : rows) {
            result.add(row.getUserAId().equals(userId) ? row.getUserBId() : row.getUserAId());
        }
        return result;
    }

    public boolean isBlockedEitherWay(Long u1, Long u2) {
        if (u1 == null || u2 == null || u1.equals(u2)) {
            return false;
        }
        Long count = blockMapper.selectCount(new LambdaQueryWrapper<Block>()
                .and(w -> w
                        .and(x -> x.eq(Block::getBlockerId, u1).eq(Block::getBlockedId, u2))
                        .or(x -> x.eq(Block::getBlockerId, u2).eq(Block::getBlockedId, u1))));
        return count != null && count > 0;
    }

    public Set<Long> findBlockedPeerIds(Long userId, Collection<Long> candidateIds) {
        if (userId == null || candidateIds == null || candidateIds.isEmpty()) {
            return Set.of();
        }
        Set<Long> filtered = new HashSet<>();
        for (Long id : candidateIds) {
            if (id != null && !id.equals(userId)) {
                filtered.add(id);
            }
        }
        if (filtered.isEmpty()) {
            return Set.of();
        }
        List<Block> rows = blockMapper.selectList(new LambdaQueryWrapper<Block>()
                .and(w -> w
                        .and(x -> x.eq(Block::getBlockerId, userId).in(Block::getBlockedId, filtered))
                        .or(x -> x.eq(Block::getBlockedId, userId).in(Block::getBlockerId, filtered))));
        Set<Long> result = new HashSet<>();
        for (Block row : rows) {
            result.add(row.getBlockerId().equals(userId) ? row.getBlockedId() : row.getBlockerId());
        }
        return result;
    }

    public UserRelation getRelation(Long viewerId, Long targetId) {
        if (viewerId == null || targetId == null || viewerId.equals(targetId)) {
            return UserRelation.NONE;
        }
        Long blockedByMe = blockMapper.selectCount(new LambdaQueryWrapper<Block>()
                .eq(Block::getBlockerId, viewerId)
                .eq(Block::getBlockedId, targetId));
        if (blockedByMe != null && blockedByMe > 0) {
            return UserRelation.BLOCKED_BY_ME;
        }
        if (areFriends(viewerId, targetId)) {
            return UserRelation.FRIEND;
        }
        List<FriendRequest> pending = friendRequestMapper.selectList(new LambdaQueryWrapper<FriendRequest>()
                .eq(FriendRequest::getStatus, "PENDING")
                .and(w -> w
                        .and(x -> x.eq(FriendRequest::getFromUserId, viewerId).eq(FriendRequest::getToUserId, targetId))
                        .or(x -> x.eq(FriendRequest::getFromUserId, targetId).eq(FriendRequest::getToUserId, viewerId))));
        for (FriendRequest req : pending) {
            if (viewerId.equals(req.getFromUserId())) {
                return UserRelation.PENDING_OUT;
            }
            if (targetId.equals(req.getFromUserId())) {
                return UserRelation.PENDING_IN;
            }
        }
        return UserRelation.NONE;
    }
}
