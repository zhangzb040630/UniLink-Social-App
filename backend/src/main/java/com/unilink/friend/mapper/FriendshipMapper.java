package com.unilink.friend.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.friend.entity.Friendship;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface FriendshipMapper extends BaseMapper<Friendship> {

    @Insert("INSERT IGNORE INTO friendships(user_a_id, user_b_id, created_at) VALUES (#{userAId}, #{userBId}, UTC_TIMESTAMP())")
    int insertIgnore(@Param("userAId") Long userAId, @Param("userBId") Long userBId);

    @Select("SELECT COUNT(*) FROM friendships WHERE user_a_id = #{userId} OR user_b_id = #{userId}")
    long countByUserId(@Param("userId") Long userId);
}
