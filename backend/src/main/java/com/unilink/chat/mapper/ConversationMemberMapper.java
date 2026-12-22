package com.unilink.chat.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.chat.entity.ConversationMember;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface ConversationMemberMapper extends BaseMapper<ConversationMember> {

    @Insert("INSERT IGNORE INTO conversation_members(" +
            "conversation_id, user_id, last_read_message_id, history_from_message_id, stranger_msg_count, joined_at) " +
            "VALUES (#{conversationId}, #{userId}, #{lastReadMessageId}, #{historyFromMessageId}, 0, UTC_TIMESTAMP())")
    int insertIgnore(@Param("conversationId") Long conversationId,
                     @Param("userId") Long userId,
                     @Param("lastReadMessageId") long lastReadMessageId,
                     @Param("historyFromMessageId") long historyFromMessageId);

    @Update("UPDATE conversation_members SET stranger_msg_count = stranger_msg_count + 1 " +
            "WHERE conversation_id = #{conversationId} AND user_id = #{userId} AND stranger_msg_count < 3")
    int incrementStrangerCountIfUnderLimit(@Param("conversationId") Long conversationId,
                                           @Param("userId") Long userId);

    @Update("UPDATE conversation_members SET last_read_message_id = GREATEST(last_read_message_id, #{lastReadMessageId}) " +
            "WHERE conversation_id = #{conversationId} AND user_id = #{userId}")
    int advanceLastRead(@Param("conversationId") Long conversationId,
                        @Param("userId") Long userId,
                        @Param("lastReadMessageId") long lastReadMessageId);
}
