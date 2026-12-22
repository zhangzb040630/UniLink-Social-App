package com.unilink.post.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.post.entity.Post;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface PostMapper extends BaseMapper<Post> {
}
