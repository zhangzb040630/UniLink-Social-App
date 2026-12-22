package com.unilink.post.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.post.entity.PostFavorite;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface PostFavoriteMapper extends BaseMapper<PostFavorite> {

    @Insert("INSERT IGNORE INTO post_favorites(post_id, user_id, created_at) VALUES (#{postId}, #{userId}, UTC_TIMESTAMP())")
    int insertIgnore(@Param("postId") Long postId, @Param("userId") Long userId);

    @Delete("DELETE FROM post_favorites WHERE post_id = #{postId} AND user_id = #{userId}")
    int deleteByPostAndUser(@Param("postId") Long postId, @Param("userId") Long userId);
}
