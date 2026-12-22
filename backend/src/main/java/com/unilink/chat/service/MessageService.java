package com.unilink.chat.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.chat.ChatType;
import com.unilink.chat.dto.ConversationItem;
import com.unilink.chat.dto.MessageDto;
import com.unilink.chat.entity.Conversation;
import com.unilink.chat.entity.ConversationMember;
import com.unilink.chat.entity.Message;
import com.unilink.chat.mapper.ConversationMapper;
import com.unilink.chat.mapper.ConversationMemberMapper;
import com.unilink.chat.mapper.MessageMapper;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.ratelimit.RateLimiter;
import com.unilink.friend.service.RelationService;
import com.unilink.team.dto.TeamSummary;
import com.unilink.team.service.TeamQueryService;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class MessageService {

    private static final int STRANGER_MAX_MESSAGES = 3;
    private static final int STRANGER_MAX_LENGTH = 30;
    private static final int NORMAL_MAX_LENGTH = 1000;
    private static final int MAX_IMAGE_URL_LENGTH = 255;
    private static final int MAX_CLIENT_MSG_ID_LENGTH = 64;
    private static final int WS_MSG_RATE_LIMIT = 30;
    private static final Duration WS_MSG_RATE_WINDOW = Duration.ofSeconds(10);

    private final ConversationMapper conversationMapper;
    private final ConversationMemberMapper conversationMemberMapper;
    private final MessageMapper messageMapper;
    private final ConversationService conversationService;
    private final RelationService relationService;
    private final UserService userService;
    private final UserCardAssembler userCardAssembler;
    private final TeamQueryService teamQueryService;
    private final RateLimiter rateLimiter;
    private final TransactionTemplate requiresNew;

    public MessageService(ConversationMapper conversationMapper,
                          ConversationMemberMapper conversationMemberMapper,
                          MessageMapper messageMapper,
                          ConversationService conversationService,
                          RelationService relationService,
                          UserService userService,
                          UserCardAssembler userCardAssembler,
                          TeamQueryService teamQueryService,
                          RateLimiter rateLimiter,
                          PlatformTransactionManager transactionManager) {
        this.conversationMapper = conversationMapper;
        this.conversationMemberMapper = conversationMemberMapper;
        this.messageMapper = messageMapper;
        this.conversationService = conversationService;
        this.relationService = relationService;
        this.userService = userService;
        this.userCardAssembler = userCardAssembler;
        this.teamQueryService = teamQueryService;
        this.rateLimiter = rateLimiter;
        this.requiresNew = new TransactionTemplate(transactionManager);
        this.requiresNew.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    public Long openPrivate(Long meId, Long peerId) {
        if (peerId == null || peerId.equals(meId)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不能与自己发起私聊");
        }
        if (!userService.isActiveUser(peerId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (relationService.isBlockedEitherWay(meId, peerId)) {
            throw new BusinessException(ErrorCode.BLOCKED);
        }
        return conversationService.ensurePrivate(meId, peerId).getId();
    }

    public PageResult<ConversationItem> listConversations(Long meId, Integer page, Integer pageSize) {
        Page<Conversation> p = PageUtils.of(page, pageSize);
        IPage<Conversation> result = conversationMapper.selectUserConversations(p, meId);
        List<Conversation> convs = result.getRecords();
        if (convs.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> convIds = convs.stream().map(Conversation::getId).toList();
        Map<Long, ConversationMember> myMemberMap = conversationMemberMapper.selectList(
                        new LambdaQueryWrapper<ConversationMember>()
                                .eq(ConversationMember::getUserId, meId)
                                .in(ConversationMember::getConversationId, convIds))
                .stream()
                .collect(Collectors.toMap(ConversationMember::getConversationId, m -> m));

        Set<Long> peerIds = new HashSet<>();
        Set<Long> teamIds = new HashSet<>();
        for (Conversation c : convs) {
            if (ChatType.PRIVATE.name().equals(c.getType())) {
                Long peerId = peerIdOf(c, meId);
                if (peerId != null) {
                    peerIds.add(peerId);
                }
            } else if (ChatType.TEAM.name().equals(c.getType()) && c.getTeamId() != null) {
                teamIds.add(c.getTeamId());
            }
        }
        Map<Long, UserCard> peerMap = userCardAssembler.assembleCardMap(peerIds);
        Set<Long> friendIds = relationService.retainFriends(meId, peerIds);
        Map<Long, TeamSummary> teamMap = teamQueryService.getSummaryMap(teamIds);

        List<ConversationItem> items = new ArrayList<>(convs.size());
        for (Conversation c : convs) {
            ConversationMember member = myMemberMap.get(c.getId());
            long historyFrom = member == null || member.getHistoryFromMessageId() == null ? 0L : member.getHistoryFromMessageId();
            long lastRead = member == null || member.getLastReadMessageId() == null ? 0L : member.getLastReadMessageId();
            int strangerCount = member == null || member.getStrangerMsgCount() == null ? 0 : member.getStrangerMsgCount();

            Message lastMsg = messageMapper.selectLatestVisible(c.getId(), historyFrom);
            long minReadId = Math.max(historyFrom, lastRead);
            long unread = messageMapper.countUnread(c.getId(), minReadId, meId);

            UserCard peerUser = null;
            TeamSummary team = null;
            Boolean isFriend = null;
            Integer strangerRemaining = null;
            boolean teamDissolved = false;

            if (ChatType.PRIVATE.name().equals(c.getType())) {
                Long peerId = peerIdOf(c, meId);
                peerUser = peerId == null ? null : peerMap.get(peerId);
                boolean friend = peerId != null && friendIds.contains(peerId);
                isFriend = friend;
                strangerRemaining = friend ? null : Math.max(0, STRANGER_MAX_MESSAGES - strangerCount);
            } else if (ChatType.TEAM.name().equals(c.getType())) {
                team = c.getTeamId() == null ? null : teamMap.get(c.getTeamId());
                teamDissolved = team == null || team.dissolved();
            }

            items.add(new ConversationItem(
                    c.getId(),
                    c.getType(),
                    peerUser,
                    team,
                    lastMsg == null ? null : toDto(lastMsg),
                    unread,
                    isFriend,
                    strangerRemaining,
                    teamDissolved,
                    c.getLastMessageAt() != null ? c.getLastMessageAt() : c.getCreatedAt()
            ));
        }
        return PageUtils.result(result, items);
    }

    public List<MessageDto> listMessages(Long meId, Long conversationId, Long beforeId, Integer limit) {
        ConversationMember member = requireMember(conversationId, meId);
        int safeLimit = (limit == null) ? 30 : Math.min(Math.max(limit, 1), 50);
        long historyFrom = member.getHistoryFromMessageId() == null ? 0L : member.getHistoryFromMessageId();
        List<Message> rows = new ArrayList<>(messageMapper.selectHistory(conversationId, historyFrom, beforeId, safeLimit));
        Collections.reverse(rows);
        return rows.stream().map(MessageService::toDto).toList();
    }

    @Transactional
    public void markRead(Long meId, Long conversationId, Long lastReadMessageId) {
        requireMember(conversationId, meId);
        if (lastReadMessageId == null || lastReadMessageId < 0) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "lastReadMessageId 参数不合法");
        }
        conversationMemberMapper.advanceLastRead(conversationId, meId, lastReadMessageId);
    }

    @Transactional
    public MessageDto send(Long userId, Long conversationId, String rawClientMsgId,
                           String rawType, String rawContent) {
        String clientMsgId = rawClientMsgId == null ? "" : rawClientMsgId.strip();
        if (clientMsgId.isEmpty() || clientMsgId.length() > MAX_CLIENT_MSG_ID_LENGTH) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "clientMsgId 需为 1-64 字符");
        }
        if (!userService.isActiveUser(userId)) {
            throw new BusinessException(ErrorCode.ACCOUNT_BANNED);
        }
        Conversation conv = conversationMapper.selectById(conversationId);
        if (conv == null) {
            throw new BusinessException(ErrorCode.NOT_CONVERSATION_MEMBER);
        }
        ConversationMember member = findMember(conversationId, userId);
        if (member == null) {
            throw new BusinessException(ErrorCode.NOT_CONVERSATION_MEMBER);
        }

        Message existing = findByClientMsgId(userId, clientMsgId);
        if (existing != null) {
            if (!conversationId.equals(existing.getConversationId())) {
                throw new BusinessException(ErrorCode.CONFLICT, "clientMsgId 已被其他会话使用");
            }
            return toDto(existing);
        }

        String type = (rawType == null || rawType.isBlank()) ? "TEXT" : rawType.strip().toUpperCase(Locale.ROOT);
        if (!"TEXT".equals(type) && !"IMAGE".equals(type)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "消息类型仅支持 TEXT 或 IMAGE");
        }

        boolean isStrangerPrivate = false;
        String content;
        if (ChatType.PRIVATE.name().equals(conv.getType())) {
            Long peerId = peerIdOf(conv, userId);
            if (!userService.isActiveUser(peerId)) {
                throw new BusinessException(ErrorCode.USER_NOT_FOUND);
            }
            if (relationService.isBlockedEitherWay(userId, peerId)) {
                throw new BusinessException(ErrorCode.BLOCKED);
            }
            boolean isFriend = relationService.areFriends(userId, peerId);
            if (!isFriend) {
                isStrangerPrivate = true;
                if (!"TEXT".equals(type)) {
                    throw new BusinessException(ErrorCode.STRANGER_NO_IMAGE);
                }
                content = validateTextContent(rawContent, STRANGER_MAX_LENGTH);
                int used = member.getStrangerMsgCount() == null ? 0 : member.getStrangerMsgCount();
                if (used >= STRANGER_MAX_MESSAGES) {
                    throw new BusinessException(ErrorCode.NOT_FRIEND_LIMIT);
                }
            } else {
                content = validateNormalContent(type, rawContent);
            }
        } else if (ChatType.TEAM.name().equals(conv.getType())) {
            TeamSummary team = teamQueryService.getSummary(conv.getTeamId());
            if (team == null || team.dissolved()) {
                throw new BusinessException(ErrorCode.TEAM_CHAT_READONLY);
            }
            content = validateNormalContent(type, rawContent);
        } else {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的会话类型");
        }

        rateLimiter.checkFixedWindow("limit:ws-msg:" + userId, WS_MSG_RATE_LIMIT, WS_MSG_RATE_WINDOW, ErrorCode.RATE_LIMITED);

        if (isStrangerPrivate) {
            int updated = conversationMemberMapper.incrementStrangerCountIfUnderLimit(conversationId, userId);
            if (updated == 0) {
                throw new BusinessException(ErrorCode.NOT_FRIEND_LIMIT);
            }
        }

        Message msg = new Message();
        msg.setConversationId(conversationId);
        msg.setSenderId(userId);
        msg.setClientMsgId(clientMsgId);
        msg.setType(type);
        msg.setContent(content);
        msg.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        try {
            messageMapper.insert(msg);
        } catch (DuplicateKeyException e) {
            Message dup = requiresNew.execute(status -> findByClientMsgId(userId, clientMsgId));
            if (dup != null && conversationId.equals(dup.getConversationId())) {
                return toDto(dup);
            }
            throw new BusinessException(ErrorCode.CONFLICT, "消息发送冲突，请重试");
        }
        conversationMapper.touchLastMessageAt(conversationId);
        conversationMemberMapper.advanceLastRead(conversationId, userId, msg.getId());
        return toDto(msg);
    }

    private ConversationMember requireMember(Long conversationId, Long userId) {
        Conversation conv = conversationMapper.selectById(conversationId);
        if (conv == null) {
            throw new BusinessException(ErrorCode.NOT_CONVERSATION_MEMBER);
        }
        ConversationMember member = findMember(conversationId, userId);
        if (member == null) {
            throw new BusinessException(ErrorCode.NOT_CONVERSATION_MEMBER);
        }
        return member;
    }

    private ConversationMember findMember(Long conversationId, Long userId) {
        return conversationMemberMapper.selectOne(new LambdaQueryWrapper<ConversationMember>()
                .eq(ConversationMember::getConversationId, conversationId)
                .eq(ConversationMember::getUserId, userId));
    }

    private Message findByClientMsgId(Long senderId, String clientMsgId) {
        return messageMapper.selectOne(new LambdaQueryWrapper<Message>()
                .eq(Message::getSenderId, senderId)
                .eq(Message::getClientMsgId, clientMsgId));
    }

    private static String validateNormalContent(String type, String rawContent) {
        if ("IMAGE".equals(type)) {
            String url = rawContent == null ? "" : rawContent.strip();
            if (url.isEmpty() || url.length() > MAX_IMAGE_URL_LENGTH || !url.startsWith("/uploads/") || url.contains("..")) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "图片地址不合法");
            }
            return url;
        }
        return validateTextContent(rawContent, NORMAL_MAX_LENGTH);
    }

    private static String validateTextContent(String rawContent, int maxLen) {
        String text = rawContent == null ? "" : rawContent.strip();
        if (text.isEmpty()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "消息内容不能为空");
        }
        if (text.length() > maxLen) {
            throw new BusinessException(ErrorCode.MSG_TOO_LONG, "单条消息不能超过 " + maxLen + " 字");
        }
        return text;
    }

    private static Long peerIdOf(Conversation conv, Long meId) {
        if (meId.equals(conv.getUserAId())) {
            return conv.getUserBId();
        }
        if (meId.equals(conv.getUserBId())) {
            return conv.getUserAId();
        }
        return null;
    }

    private static MessageDto toDto(Message m) {
        return new MessageDto(
                m.getId(),
                m.getConversationId(),
                m.getSenderId(),
                m.getType(),
                m.getContent(),
                m.getClientMsgId(),
                m.getCreatedAt()
        );
    }
}
