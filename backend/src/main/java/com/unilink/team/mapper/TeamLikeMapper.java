package com.unilink.team.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.team.entity.TeamLike;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface TeamLikeMapper extends BaseMapper<TeamLike> {

    @Insert("INSERT IGNORE INTO team_likes(team_id, user_id, created_at) VALUES (#{teamId}, #{userId}, UTC_TIMESTAMP())")
    int insertIgnore(@Param("teamId") Long teamId, @Param("userId") Long userId);

    @Delete("DELETE FROM team_likes WHERE team_id = #{teamId} AND user_id = #{userId}")
    int deleteByTeamAndUser(@Param("teamId") Long teamId, @Param("userId") Long userId);
}
