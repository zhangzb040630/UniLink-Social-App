package com.unilink.team.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.team.entity.TeamFavorite;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface TeamFavoriteMapper extends BaseMapper<TeamFavorite> {

    @Insert("INSERT IGNORE INTO team_favorites(team_id, user_id, created_at) VALUES (#{teamId}, #{userId}, UTC_TIMESTAMP())")
    int insertIgnore(@Param("teamId") Long teamId, @Param("userId") Long userId);

    @Delete("DELETE FROM team_favorites WHERE team_id = #{teamId} AND user_id = #{userId}")
    int deleteByTeamAndUser(@Param("teamId") Long teamId, @Param("userId") Long userId);
}
