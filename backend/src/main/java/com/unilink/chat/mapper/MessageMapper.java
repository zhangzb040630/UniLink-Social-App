package com.unilink.chat.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.chat.entity.Message;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface MessageMapper extends BaseMapper<Message> {

    @Select("SELECT COALESCE(MAX(id), 0) FROM messages WHERE conversation_id = #{conversationId}")
    long selectMaxIdByConversationId(@Param("conversationId") Long conversationId);
}
