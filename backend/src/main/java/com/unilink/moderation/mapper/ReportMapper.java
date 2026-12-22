package com.unilink.moderation.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.moderation.entity.Report;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface ReportMapper extends BaseMapper<Report> {

    @Update("UPDATE reports "
            + "SET status = #{status}, handler_id = #{handlerId}, handle_action = #{handleAction}, handled_at = UTC_TIMESTAMP() "
            + "WHERE id = #{id} AND status = 'PENDING'")
    int markHandledIfPending(@Param("id") Long id,
                             @Param("status") String status,
                             @Param("handlerId") Long handlerId,
                             @Param("handleAction") String handleAction);
}
