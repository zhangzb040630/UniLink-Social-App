package com.unilink.post.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.post.dto.PostInteractionRow;
import com.unilink.post.entity.Post;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface PostMapper extends BaseMapper<Post> {

    IPage<PostInteractionRow> selectLikedPosts(Page<PostInteractionRow> page, @Param("viewerId") Long viewerId);

    IPage<PostInteractionRow> selectFavoritedPosts(Page<PostInteractionRow> page, @Param("viewerId") Long viewerId);
}
