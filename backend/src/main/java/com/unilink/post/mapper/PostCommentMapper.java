package com.unilink.post.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.post.entity.PostComment;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

import java.util.List;

@Mapper
public interface PostCommentMapper extends BaseMapper<PostComment> {

    @Update("UPDATE post_comments SET deleted = 1 WHERE id = #{id} AND deleted = 0")
    int softDeleteByIdIfActive(@Param("id") Long id);

    @Update("UPDATE post_comments SET deleted = 1 WHERE root_id = #{rootId} AND deleted = 0")
    int softDeleteRepliesByRootId(@Param("rootId") Long rootId);

    IPage<PostComment> selectVisibleRootComments(Page<PostComment> page,
                                                 @Param("postId") Long postId,
                                                 @Param("viewerId") Long viewerId);

    IPage<PostComment> selectVisibleReplies(Page<PostComment> page,
                                            @Param("postId") Long postId,
                                            @Param("rootId") Long rootId,
                                            @Param("viewerId") Long viewerId);

    List<PostComment> selectAllVisibleRepliesByRootIds(@Param("postId") Long postId,
                                                       @Param("rootIds") List<Long> rootIds,
                                                       @Param("viewerId") Long viewerId);
}
