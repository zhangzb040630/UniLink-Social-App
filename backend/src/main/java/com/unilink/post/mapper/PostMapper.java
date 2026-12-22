package com.unilink.post.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.post.dto.PostInteractionRow;
import com.unilink.post.entity.Post;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface PostMapper extends BaseMapper<Post> {

    IPage<PostInteractionRow> selectLikedPosts(Page<PostInteractionRow> page, @Param("viewerId") Long viewerId);

    IPage<PostInteractionRow> selectFavoritedPosts(Page<PostInteractionRow> page, @Param("viewerId") Long viewerId);

    IPage<Post> selectFeed(Page<Post> page, @Param("viewerId") Long viewerId);

    IPage<Post> selectUserHomePosts(Page<Post> page, @Param("authorId") Long authorId, @Param("viewerId") Long viewerId);

    IPage<Post> selectAdminPosts(Page<Post> page, @Param("keyword") String keyword, @Param("deleted") Boolean deleted);

    @Update("UPDATE posts SET like_count = like_count + 1 WHERE id = #{postId}")
    int incrementLikeCount(@Param("postId") Long postId);

    @Update("UPDATE posts SET like_count = GREATEST(like_count - 1, 0) WHERE id = #{postId}")
    int decrementLikeCount(@Param("postId") Long postId);

    @Update("UPDATE posts SET favorite_count = favorite_count + 1 WHERE id = #{postId}")
    int incrementFavoriteCount(@Param("postId") Long postId);

    @Update("UPDATE posts SET favorite_count = GREATEST(favorite_count - 1, 0) WHERE id = #{postId}")
    int decrementFavoriteCount(@Param("postId") Long postId);

    @Update("UPDATE posts SET comment_count = comment_count + 1 WHERE id = #{postId}")
    int incrementCommentCount(@Param("postId") Long postId);

    @Update("UPDATE posts SET comment_count = GREATEST(comment_count - #{delta}, 0) WHERE id = #{postId}")
    int decrementCommentCount(@Param("postId") Long postId, @Param("delta") int delta);
}
