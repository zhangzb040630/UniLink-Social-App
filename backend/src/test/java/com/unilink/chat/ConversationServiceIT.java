package com.unilink.chat;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.chat.entity.Conversation;
import com.unilink.chat.entity.ConversationMember;
import com.unilink.chat.entity.Message;
import com.unilink.chat.mapper.ConversationMemberMapper;
import com.unilink.chat.mapper.MessageMapper;
import com.unilink.chat.service.ConversationService;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.lock.RedisLockHelper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ConversationServiceIT extends AbstractIntegrationTest {

    @Autowired
    private ConversationService conversationService;

    @Autowired
    private ConversationMemberMapper conversationMemberMapper;

    @Autowired
    private MessageMapper messageMapper;

    @Autowired
    private RedisLockHelper redisLockHelper;

    @Test
    void ensure_private_is_idempotent_regardless_of_order() {
        Conversation c1 = conversationService.ensurePrivate(10L, 20L);
        Conversation c2 = conversationService.ensurePrivate(20L, 10L);
        assertEquals(c1.getId(), c2.getId());
        assertEquals(10L, c1.getUserAId());
        assertEquals(20L, c1.getUserBId());

        List<Long> members = conversationService.memberIds(c1.getId());
        assertEquals(2, members.size());
        assertTrue(conversationService.isMember(c1.getId(), 10L));
        assertTrue(conversationService.isMember(c1.getId(), 20L));
        assertFalse(conversationService.isMember(c1.getId(), 30L));

        ConversationMember cm = conversationMemberMapper.selectOne(new LambdaQueryWrapper<ConversationMember>()
                .eq(ConversationMember::getConversationId, c1.getId())
                .eq(ConversationMember::getUserId, 10L));
        assertEquals(0L, cm.getHistoryFromMessageId());
        assertEquals(0L, cm.getLastReadMessageId());
        assertEquals(0, cm.getStrangerMsgCount());
    }

    @Test
    void team_new_member_starts_history_from_latest_message_and_can_be_removed() {
        long teamId = 9001L;
        Conversation conv = conversationService.ensureTeam(teamId);
        conversationService.addTeamMember(teamId, 1L);

        Message m1 = new Message();
        m1.setConversationId(conv.getId());
        m1.setSenderId(1L);
        m1.setClientMsgId("c1");
        m1.setType("TEXT");
        m1.setContent("old message 1");
        m1.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        messageMapper.insert(m1);

        Message m2 = new Message();
        m2.setConversationId(conv.getId());
        m2.setSenderId(1L);
        m2.setClientMsgId("c2");
        m2.setType("TEXT");
        m2.setContent("old message 2");
        m2.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        messageMapper.insert(m2);

        // 新成员 2 加入，history_from_message_id 应等于 m2.id
        conversationService.addTeamMember(teamId, 2L);
        // 幂等重复加入不报错且不覆盖
        conversationService.addTeamMember(teamId, 2L);

        ConversationMember mMember = conversationMemberMapper.selectOne(new LambdaQueryWrapper<ConversationMember>()
                .eq(ConversationMember::getConversationId, conv.getId())
                .eq(ConversationMember::getUserId, 2L));
        assertEquals(m2.getId(), mMember.getHistoryFromMessageId());
        assertEquals(m2.getId(), mMember.getLastReadMessageId());
        assertEquals(2, conversationService.memberIds(conv.getId()).size());

        // 移除成员 2
        conversationService.removeTeamMember(teamId, 2L);
        assertFalse(conversationService.isMember(conv.getId(), 2L));
        assertEquals(1, conversationService.memberIds(conv.getId()).size());
    }

    @Test
    void redis_lock_helper_prevents_cross_thread_acquisition_and_supports_reentrancy() throws Exception {
        String key = "lock:test:1";
        String res = redisLockHelper.executeWithLock(key, Duration.ofSeconds(5), () -> {
            // Redisson RLock 支持同线程可重入，不会死锁，也不会提前释放外层锁
            String inner = redisLockHelper.executeWithLock(key, Duration.ofSeconds(5), () -> "inner");
            assertEquals("inner", inner);

            // 不同线程非阻塞抢同一把锁必须被 RATE_LIMITED 拒绝
            java.util.concurrent.CompletableFuture<BusinessException> otherThreadEx =
                    java.util.concurrent.CompletableFuture.supplyAsync(() ->
                            assertThrows(BusinessException.class,
                                    () -> redisLockHelper.executeWithLock(key, Duration.ofSeconds(5), () -> "other")));
            BusinessException ex = otherThreadEx.join();
            assertEquals(ErrorCode.RATE_LIMITED, ex.getErrorCode());
            return "outer";
        });
        assertEquals("outer", res);
        // 锁已释放，可再次获取
        assertEquals("again", redisLockHelper.executeWithLock(key, Duration.ofSeconds(5), () -> "again"));
    }
}
