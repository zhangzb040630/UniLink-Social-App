package com.unilink.chat.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.chat.ChatType;
import com.unilink.chat.entity.Conversation;
import com.unilink.chat.entity.ConversationMember;
import com.unilink.chat.mapper.ConversationMapper;
import com.unilink.chat.mapper.ConversationMemberMapper;
import com.unilink.chat.mapper.MessageMapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class ConversationService {

    private final ConversationMapper conversationMapper;
    private final ConversationMemberMapper conversationMemberMapper;
    private final MessageMapper messageMapper;

    public ConversationService(ConversationMapper conversationMapper,
                               ConversationMemberMapper conversationMemberMapper,
                               MessageMapper messageMapper) {
        this.conversationMapper = conversationMapper;
        this.conversationMemberMapper = conversationMemberMapper;
        this.messageMapper = messageMapper;
    }

    @Transactional
    public Conversation ensurePrivate(Long userA, Long userB) {
        if (userA == null || userB == null || userA.equals(userB)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "私聊用户参数不合法");
        }
        long a = Math.min(userA, userB);
        long b = Math.max(userA, userB);
        conversationMapper.insertIgnorePrivate(a, b);
        Conversation conv = conversationMapper.selectOne(new LambdaQueryWrapper<Conversation>()
                .eq(Conversation::getType, ChatType.PRIVATE.name())
                .eq(Conversation::getUserAId, a)
                .eq(Conversation::getUserBId, b));
        if (conv == null) {
            throw new BusinessException(ErrorCode.CONFLICT, "创建私聊会话失败，请重试");
        }
        conversationMemberMapper.insertIgnore(conv.getId(), a, 0L, 0L);
        conversationMemberMapper.insertIgnore(conv.getId(), b, 0L, 0L);
        return conv;
    }

    @Transactional
    public Conversation ensureTeam(Long teamId) {
        if (teamId == null) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "队伍 ID 不能为空");
        }
        conversationMapper.insertIgnoreTeam(teamId);
        Conversation conv = conversationMapper.selectOne(new LambdaQueryWrapper<Conversation>()
                .eq(Conversation::getType, ChatType.TEAM.name())
                .eq(Conversation::getTeamId, teamId));
        if (conv == null) {
            throw new BusinessException(ErrorCode.CONFLICT, "创建队伍群聊失败，请重试");
        }
        return conv;
    }

    public Long findTeamConversationId(Long teamId) {
        if (teamId == null) {
            return null;
        }
        Conversation conv = conversationMapper.selectOne(new LambdaQueryWrapper<Conversation>()
                .eq(Conversation::getType, ChatType.TEAM.name())
                .eq(Conversation::getTeamId, teamId));
        return conv == null ? null : conv.getId();
    }

    @Transactional
    public void addTeamMember(Long teamId, Long userId) {
        Conversation conv = ensureTeam(teamId);
        long maxMsgId = messageMapper.selectMaxIdByConversationId(conv.getId());
        conversationMemberMapper.insertIgnore(conv.getId(), userId, maxMsgId, maxMsgId);
    }

    @Transactional
    public void removeTeamMember(Long teamId, Long userId) {
        Long convId = findTeamConversationId(teamId);
        if (convId != null) {
            removeMember(convId, userId);
        }
    }

    public void removeMember(Long conversationId, Long userId) {
        if (conversationId == null || userId == null) {
            return;
        }
        conversationMemberMapper.delete(new LambdaQueryWrapper<ConversationMember>()
                .eq(ConversationMember::getConversationId, conversationId)
                .eq(ConversationMember::getUserId, userId));
    }

    public List<Long> memberIds(Long conversationId) {
        if (conversationId == null) {
            return List.of();
        }
        return conversationMemberMapper.selectList(new LambdaQueryWrapper<ConversationMember>()
                        .eq(ConversationMember::getConversationId, conversationId))
                .stream()
                .map(ConversationMember::getUserId)
                .toList();
    }

    public boolean isMember(Long conversationId, Long userId) {
        if (conversationId == null || userId == null) {
            return false;
        }
        Long count = conversationMemberMapper.selectCount(new LambdaQueryWrapper<ConversationMember>()
                .eq(ConversationMember::getConversationId, conversationId)
                .eq(ConversationMember::getUserId, userId));
        return count != null && count > 0;
    }
}
