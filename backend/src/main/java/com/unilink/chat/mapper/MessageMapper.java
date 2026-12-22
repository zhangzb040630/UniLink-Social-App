package com.unilink.chat.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.chat.entity.Message;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;

@Mapper
public interface MessageMapper extends BaseMapper<Message> {

    @Select("SELECT COALESCE(MAX(id), 0) FROM messages WHERE conversation_id = #{conversationId}")
    long selectMaxIdByConversationId(@Param("conversationId") Long conversationId);

    List<Message> selectHistory(@Param("conversationId") Long conversationId,
                                @Param("historyFromMessageId") long historyFromMessageId,
                                @Param("beforeId") Long beforeId,
                                @Param("limit") int limit);

    @Select("SELECT * FROM messages WHERE conversation_id = #{conversationId} AND id > #{historyFromMessageId} " +
            "ORDER BY id DESC LIMIT 1")
    Message selectLatestVisible(@Param("conversationId") Long conversationId,
                                @Param("historyFromMessageId") long historyFromMessageId);

    @Select("SELECT COUNT(*) FROM messages WHERE conversation_id = #{conversationId} " +
            "AND id > #{minReadId} AND sender_id <> #{userId}")
    long countUnread(@Param("conversationId") Long conversationId,
                     @Param("minReadId") long minReadId,
                     @Param("userId") Long userId);
}
