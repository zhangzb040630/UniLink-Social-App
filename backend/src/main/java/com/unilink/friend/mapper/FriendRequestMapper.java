package com.unilink.friend.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.friend.entity.FriendRequest;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface FriendRequestMapper extends BaseMapper<FriendRequest> {

    @Update("UPDATE friend_requests SET status = #{status}, handled_at = UTC_TIMESTAMP() " +
            "WHERE id = #{id} AND status = 'PENDING'")
    int updateStatusIfPending(@Param("id") Long id, @Param("status") String status);

    @Update("UPDATE friend_requests SET status = 'CANCELLED', handled_at = UTC_TIMESTAMP() " +
            "WHERE status = 'PENDING' AND ((from_user_id = #{u1} AND to_user_id = #{u2}) " +
            "OR (from_user_id = #{u2} AND to_user_id = #{u1}))")
    int cancelPendingBetween(@Param("u1") Long u1, @Param("u2") Long u2);
}
