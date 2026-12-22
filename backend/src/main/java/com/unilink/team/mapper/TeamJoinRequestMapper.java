package com.unilink.team.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.team.entity.TeamJoinRequest;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface TeamJoinRequestMapper extends BaseMapper<TeamJoinRequest> {

    @Update("UPDATE team_join_requests SET status = #{status}, handled_at = UTC_TIMESTAMP() " +
            "WHERE id = #{id} AND status = 'PENDING'")
    int updateStatusIfPending(@Param("id") Long id, @Param("status") String status);

    @Update("UPDATE team_join_requests SET status = 'CANCELLED', handled_at = UTC_TIMESTAMP() " +
            "WHERE team_id = #{teamId} AND status = 'PENDING'")
    int cancelAllPendingByTeamId(@Param("teamId") Long teamId);
}
