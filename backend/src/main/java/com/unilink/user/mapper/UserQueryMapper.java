package com.unilink.user.mapper;

import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.user.dto.AdminTagRow;
import com.unilink.user.dto.AdminUserRow;
import com.unilink.user.dto.SearchTagItem;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import java.time.LocalDate;
import java.util.List;

@Mapper
public interface UserQueryMapper {

    IPage<Long> selectPlazaUsers(Page<Long> page,
                                 @Param("viewerId") Long viewerId,
                                 @Param("tagIds") List<Long> tagIds,
                                 @Param("gender") String gender,
                                 @Param("birthdayMin") LocalDate birthdayMin,
                                 @Param("birthdayMax") LocalDate birthdayMax,
                                 @Param("city") String city,
                                 @Param("keyword") String keyword);

    List<Long> selectRecommendCandidateIds(@Param("viewerId") Long viewerId);

    IPage<Long> selectSearchUserIds(Page<Long> page,
                                    @Param("viewerId") Long viewerId,
                                    @Param("keyword") String keyword);

    List<SearchTagItem> selectSearchTags(@Param("keyword") String keyword);

    IPage<AdminUserRow> selectAdminUsers(Page<AdminUserRow> page,
                                         @Param("keyword") String keyword,
                                         @Param("status") String status);

    IPage<AdminTagRow> selectAdminTags(Page<AdminTagRow> page,
                                       @Param("onlyCustom") boolean onlyCustom,
                                       @Param("keyword") String keyword);
}
