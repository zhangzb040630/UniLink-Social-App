package com.unilink.user;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class UserMapperIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;
    @Autowired
    UserProfileMapper userProfileMapper;
    @Autowired
    TagMapper tagMapper;
    @Autowired
    UserTagMapper userTagMapper;

    @Test
    void inserts_and_reads_user_entities() {
        User user = new User();
        user.setUsername(uniqueUsername());
        user.setPasswordHash("x");
        user.setPhone(uniquePhone());
        user.setRole("USER");
        user.setStatus("ACTIVE");
        user.setOnboardingDone(false);
        userMapper.insert(user);
        assertThat(user.getId()).isNotNull();

        User loaded = userMapper.selectById(user.getId());
        assertThat(loaded.getUsername()).isEqualTo(user.getUsername());
        assertThat(loaded.getOnboardingDone()).isFalse();
        assertThat(loaded.getCreatedAt()).isNotNull();

        UserProfile profile = new UserProfile();
        profile.setUserId(user.getId());
        profile.setNickname("小野");
        profile.setGender("UNKNOWN");
        userProfileMapper.insert(profile);
        assertThat(userProfileMapper.selectById(user.getId()).getNickname()).isEqualTo("小野");

        Tag preset = tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, "音乐"));
        assertThat(preset).isNotNull();
        assertThat(preset.getIsPreset()).isTrue();

        UserTag link = new UserTag();
        link.setUserId(user.getId());
        link.setTagId(preset.getId());
        userTagMapper.insert(link);
        assertThat(userTagMapper.selectCount(
                new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, user.getId()))).isEqualTo(1L);
    }
}
