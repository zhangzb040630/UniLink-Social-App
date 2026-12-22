package com.unilink.chat.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.chat.entity.ConversationMember;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface ConversationMemberMapper extends BaseMapper<ConversationMember> {

    @Insert("INSERT IGNORE INTO conversation_members(" +
            "conversation_id, user_id, last_read_message_id, history_from_message_id, stranger_msg_count, joined_at) " +
            "VALUES (#{conversationId}, #{userId}, #{lastReadMessageId}, #{historyFromMessageId}, 0, UTC_TIMESTAMP())")
    int insertIgnore(@Param("conversationId") Long conversationId,
                     @Param("userId") Long userId,
                     @Param("lastReadMessageId") long lastReadMessageId,
                     @Param("historyFromMessageId") long historyFromMessageId);
}
