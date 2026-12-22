package com.unilink.chat.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.chat.entity.Conversation;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface ConversationMapper extends BaseMapper<Conversation> {

    @Insert("INSERT IGNORE INTO conversations(type, user_a_id, user_b_id, created_at) " +
            "VALUES ('PRIVATE', #{userAId}, #{userBId}, UTC_TIMESTAMP())")
    int insertIgnorePrivate(@Param("userAId") Long userAId, @Param("userBId") Long userBId);

    @Insert("INSERT IGNORE INTO conversations(type, team_id, created_at) " +
            "VALUES ('TEAM', #{teamId}, UTC_TIMESTAMP())")
    int insertIgnoreTeam(@Param("teamId") Long teamId);

    @Update("UPDATE conversations SET last_message_at = UTC_TIMESTAMP() WHERE id = #{id}")
    int touchLastMessageAt(@Param("id") Long id);

    IPage<Conversation> selectUserConversations(Page<Conversation> page, @Param("userId") Long userId);
}
