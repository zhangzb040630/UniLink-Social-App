package com.unilink.friend.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.friend.entity.Block;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BlockMapper extends BaseMapper<Block> {

    @Insert("INSERT IGNORE INTO blocks(blocker_id, blocked_id, created_at) VALUES (#{blockerId}, #{blockedId}, UTC_TIMESTAMP())")
    int insertIgnore(@Param("blockerId") Long blockerId, @Param("blockedId") Long blockedId);
}
