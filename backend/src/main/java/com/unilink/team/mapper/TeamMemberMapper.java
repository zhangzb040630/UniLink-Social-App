package com.unilink.team.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.team.entity.TeamMember;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface TeamMemberMapper extends BaseMapper<TeamMember> {

    @Select("SELECT COUNT(*) FROM team_members WHERE team_id = #{teamId}")
    int countByTeamId(@Param("teamId") Long teamId);

    List<Map<String, Object>> selectMemberCounts(@Param("teamIds") List<Long> teamIds);
}
