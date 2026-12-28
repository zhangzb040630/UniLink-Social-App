package com.unilink.team.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.team.dto.TeamInteractionRow;
import com.unilink.team.entity.Team;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface TeamMapper extends BaseMapper<Team> {

    @Select("SELECT * FROM teams WHERE id = #{teamId} FOR UPDATE")
    Team selectByIdForUpdate(@Param("teamId") Long teamId);

    IPage<Team> selectVisibleTeams(Page<Team> page,
                                   @Param("viewerId") Long viewerId,
                                   @Param("keyword") String keyword);

    IPage<Team> selectMyCreatedTeams(Page<Team> page, @Param("viewerId") Long viewerId);

    IPage<Team> selectMyJoinedTeams(Page<Team> page, @Param("viewerId") Long viewerId);

    IPage<TeamInteractionRow> selectLikedTeams(Page<TeamInteractionRow> page, @Param("viewerId") Long viewerId);

    IPage<TeamInteractionRow> selectFavoritedTeams(Page<TeamInteractionRow> page, @Param("viewerId") Long viewerId);

    IPage<Team> selectAdminTeams(Page<Team> page,
                                 @Param("keyword") String keyword,
                                 @Param("status") String status);

    @Update("UPDATE teams SET like_count = like_count + 1 WHERE id = #{teamId}")
    int incrementLikeCount(@Param("teamId") Long teamId);

    @Update("UPDATE teams SET like_count = GREATEST(like_count - 1, 0) WHERE id = #{teamId}")
    int decrementLikeCount(@Param("teamId") Long teamId);

    @Update("UPDATE teams SET favorite_count = favorite_count + 1 WHERE id = #{teamId}")
    int incrementFavoriteCount(@Param("teamId") Long teamId);

    @Update("UPDATE teams SET favorite_count = GREATEST(favorite_count - 1, 0) WHERE id = #{teamId}")
    int decrementFavoriteCount(@Param("teamId") Long teamId);
}
