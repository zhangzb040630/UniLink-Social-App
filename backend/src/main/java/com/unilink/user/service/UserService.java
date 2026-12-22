package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.TagDto;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class UserService {

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserTagMapper userTagMapper;
    private final TagMapper tagMapper;

    public UserService(UserMapper userMapper, UserProfileMapper userProfileMapper,
                       UserTagMapper userTagMapper, TagMapper tagMapper) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userTagMapper = userTagMapper;
        this.tagMapper = tagMapper;
    }

    public boolean isOnboardingDone(Long userId) {
        User user = userMapper.selectById(userId);
        return user != null && Boolean.TRUE.equals(user.getOnboardingDone());
    }

    public MeResponse getMe(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED);
        }
        return buildMe(user);
    }

    public MeResponse buildMe(User user) {
        UserProfile profile = userProfileMapper.selectById(user.getId());
        List<TagDto> tags = loadTags(user.getId());
        MeResponse.ProfileDto dto;
        if (profile == null) {
            dto = new MeResponse.ProfileDto(user.getId(), user.getUsername(), null, "UNKNOWN",
                    null, null, null, null, null, null, tags);
        } else {
            dto = new MeResponse.ProfileDto(user.getId(), profile.getNickname(), profile.getAvatarUrl(),
                    profile.getGender(), profile.getBirthday(), profile.getSchool(), profile.getMajorOrJob(),
                    profile.getCity(), profile.getBio(), profile.getCurrentStatus(), tags);
        }
        return new MeResponse(user.getId(), user.getUsername(), user.getPhone(), user.getEmail(),
                user.getRole(), Boolean.TRUE.equals(user.getOnboardingDone()), dto);
    }

    private List<TagDto> loadTags(Long userId) {
        List<UserTag> links = userTagMapper.selectList(
                new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, userId));
        if (links.isEmpty()) {
            return List.of();
        }
        List<Long> ids = links.stream().map(UserTag::getTagId).toList();
        return tagMapper.selectBatchIds(ids).stream()
                .map(t -> new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset())))
                .toList();
    }
}
