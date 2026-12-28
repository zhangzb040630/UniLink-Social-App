package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.recommend.service.RecommendCache;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.TagDto;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class UserService {

    private static final Logger log = LoggerFactory.getLogger(UserService.class);

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserTagMapper userTagMapper;
    private final TagMapper tagMapper;
    private final TagService tagService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final PasswordEncoder passwordEncoder;
    private final RecommendCache recommendCache;

    public UserService(UserMapper userMapper, UserProfileMapper userProfileMapper,
                       UserTagMapper userTagMapper, TagMapper tagMapper,
                       TagService tagService, SensitiveWordFilter sensitiveWordFilter,
                       PasswordEncoder passwordEncoder, RecommendCache recommendCache) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userTagMapper = userTagMapper;
        this.tagMapper = tagMapper;
        this.tagService = tagService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.passwordEncoder = passwordEncoder;
        this.recommendCache = recommendCache;
    }

    public boolean isOnboardingDone(Long userId) {
        User user = userMapper.selectById(userId);
        return user != null && Boolean.TRUE.equals(user.getOnboardingDone());
    }

    public boolean isActiveUser(Long userId) {
        if (userId == null) {
            return false;
        }
        User user = userMapper.selectById(userId);
        return user != null && "ACTIVE".equals(user.getStatus());
    }

    public boolean isReportableUser(Long userId) {
        if (userId == null) {
            return false;
        }
        User user = userMapper.selectById(userId);
        return user != null && "ACTIVE".equals(user.getStatus()) && "USER".equals(user.getRole());
    }

    public Set<Long> filterActiveUserIds(Collection<Long> userIds) {
        if (userIds == null || userIds.isEmpty()) {
            return Set.of();
        }
        Set<Long> uniqueIds = userIds.stream()
                .filter(id -> id != null)
                .collect(Collectors.toCollection(LinkedHashSet::new));
        if (uniqueIds.isEmpty()) {
            return Set.of();
        }
        return userMapper.selectBatchIds(uniqueIds).stream()
                .filter(u -> "ACTIVE".equals(u.getStatus()))
                .map(User::getId)
                .collect(Collectors.toSet());
    }

    public String getNickname(Long userId) {
        if (userId == null) {
            return "";
        }
        UserProfile profile = userProfileMapper.selectById(userId);
        if (profile != null && profile.getNickname() != null && !profile.getNickname().isBlank()) {
            return profile.getNickname();
        }
        User user = userMapper.selectById(userId);
        return user != null && user.getUsername() != null ? user.getUsername() : "";
    }

    public User findByUsername(String username) {
        return userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, username));
    }

    public boolean existsUsername(String username) {
        return userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getUsername, username)) > 0;
    }

    public boolean existsPhone(String phone) {
        return userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getPhone, phone)) > 0;
    }

    public boolean existsEmail(String email) {
        return userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getEmail, email)) > 0;
    }

    @Transactional
    public User createAccount(String username, String passwordHash, String phone, String email) {
        User user = new User();
        user.setUsername(username);
        user.setPasswordHash(passwordHash);
        user.setPhone(phone);
        user.setEmail(email);
        user.setRole("USER");
        user.setStatus("ACTIVE");
        user.setOnboardingDone(false);
        userMapper.insert(user);
        UserProfile profile = new UserProfile();
        profile.setUserId(user.getId());
        profile.setNickname(DefaultNicknameGenerator.generate());
        profile.setGender("UNKNOWN");
        userProfileMapper.insert(profile);
        return user;
    }

    public void updateLastActiveAt(Long userId) {
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getLastActiveAt, LocalDateTime.now(ZoneOffset.UTC)));
    }

    @Transactional
    public void banUserStatus(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if ("ADMIN".equals(user.getRole())) {
            throw new BusinessException(ErrorCode.CANNOT_BAN_ADMIN);
        }
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getStatus, "BANNED")
                .set(User::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
    }

    @Transactional
    public void unbanUserStatus(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if ("ADMIN".equals(user.getRole())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "管理员账号无需解封");
        }
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getStatus, "ACTIVE")
                .set(User::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
    }

    public long countNormalUsers() {
        Long count = userMapper.selectCount(new LambdaQueryWrapper<User>()
                .eq(User::getRole, "USER"));
        return count == null ? 0L : count;
    }

    @Transactional
    public void seedAdminIfMissing(String username, String rawPassword) {
        User existingAdmin = userMapper.selectOne(new LambdaQueryWrapper<User>()
                .eq(User::getRole, "ADMIN").orderByAsc(User::getId).last("LIMIT 1"));
        if (existingAdmin != null) {
            if (!passwordEncoder.matches(rawPassword, existingAdmin.getPasswordHash())) {
                log.warn("已存在管理员账号，ADMIN_PASSWORD 与现有密码不一致时不会自动覆盖");
            }
            return;
        }
        if (userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getUsername, username)) > 0) {
            log.warn("账号 {} 已被普通用户占用，跳过管理员初始化", username);
            return;
        }
        try {
            User admin = new User();
            admin.setUsername(username);
            admin.setPasswordHash(passwordEncoder.encode(rawPassword));
            admin.setPhone("admin");
            admin.setRole("ADMIN");
            admin.setStatus("ACTIVE");
            admin.setOnboardingDone(true);
            userMapper.insert(admin);
            UserProfile profile = new UserProfile();
            profile.setUserId(admin.getId());
            profile.setNickname("管理员");
            profile.setGender("UNKNOWN");
            userProfileMapper.insert(profile);
        } catch (DuplicateKeyException e) {
            log.warn("管理员账号初始化冲突（可能为并发启动），跳过: {}", e.getMessage());
        }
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
            dto = new MeResponse.ProfileDto(user.getId(), user.getUsername(), null, null, "UNKNOWN",
                    null, null, null, null, null, null, tags);
        } else {
            dto = new MeResponse.ProfileDto(user.getId(), profile.getNickname(), profile.getAvatarUrl(),
                    profile.getCoverUrl(), profile.getGender(), profile.getBirthday(), profile.getSchool(),
                    profile.getMajorOrJob(), profile.getCity(), profile.getBio(), profile.getCurrentStatus(), tags);
        }
        return new MeResponse(user.getId(), user.getUsername(), user.getPhone(), user.getEmail(),
                user.getRole(), Boolean.TRUE.equals(user.getOnboardingDone()), dto);
    }

    public MeResponse updateProfile(Long userId, UpdateProfileRequest req) {
        sensitiveWordFilter.check(req.nickname(), req.bio(), req.currentStatus());
        UserProfile profile = userProfileMapper.selectById(userId);
        if (profile == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (req.birthday() != null && req.birthday().isAfter(LocalDate.now(ZoneOffset.UTC))) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "生日不能晚于今天");
        }
        String gender = req.gender() == null ? "UNKNOWN" : req.gender();
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId)
                .set(UserProfile::getNickname, req.nickname().strip())
                .set(UserProfile::getGender, gender)
                .set(UserProfile::getBirthday, req.birthday())
                .set(UserProfile::getSchool, trimToNull(req.school()))
                .set(UserProfile::getMajorOrJob, trimToNull(req.majorOrJob()))
                .set(UserProfile::getCity, trimToNull(req.city()))
                .set(UserProfile::getBio, trimToNull(req.bio()))
                .set(UserProfile::getCurrentStatus, trimToNull(req.currentStatus())));
        recommendCache.evict(userId);
        return getMe(userId);
    }

    @Transactional
    public MeResponse updateTags(Long userId, UpdateTagsRequest req) {
        List<Long> ids = resolveTagIds(userId, req.tagIds(), req.customTags());
        if (ids.size() < 3 || ids.size() > 15) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID);
        }
        replaceTags(userId, ids);
        recommendCache.evict(userId);
        return getMe(userId);
    }

    @Transactional
    public MeResponse completeOnboarding(Long userId, OnboardingRequest req) {
        User user = userMapper.selectById(userId);
        if (user != null && Boolean.TRUE.equals(user.getOnboardingDone())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "已完成新手引导，请通过编辑资料修改");
        }
        sensitiveWordFilter.check(req.currentStatus());
        List<Long> ids = resolveTagIds(userId, req.tagIds(), req.customTags());
        if (ids.size() < 3 || ids.size() > 5) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID, "请选择 3~5 个兴趣标签");
        }
        replaceTags(userId, ids);
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId)
                .set(UserProfile::getCurrentStatus, req.currentStatus().strip()));
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getOnboardingDone, true));
        recommendCache.evict(userId);
        return getMe(userId);
    }

    public void updatePassword(Long userId, ChangePasswordRequest req) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED);
        }
        if (!passwordEncoder.matches(req.oldPassword(), user.getPasswordHash())) {
            throw new BusinessException(ErrorCode.OLD_PASSWORD_WRONG);
        }
        if (req.newPassword().getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "密码过长");
        }
        if (passwordEncoder.matches(req.newPassword(), user.getPasswordHash())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "新密码不能与旧密码相同");
        }
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getPasswordHash, passwordEncoder.encode(req.newPassword())));
    }

    public MeResponse updateEmail(Long userId, String email) {
        String normalized = email.strip().toLowerCase(Locale.ROOT);
        Long count = userMapper.selectCount(new LambdaQueryWrapper<User>()
                .eq(User::getEmail, normalized).ne(User::getId, userId));
        if (count != null && count > 0) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }
        try {
            userMapper.update(null, new LambdaUpdateWrapper<User>()
                    .eq(User::getId, userId).set(User::getEmail, normalized));
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }
        return getMe(userId);
    }

    public MeResponse updateAvatar(Long userId, String url) {
        if (url == null || !url.startsWith("/uploads/")) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "头像地址不合法");
        }
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId).set(UserProfile::getAvatarUrl, url));
        return getMe(userId);
    }

    public MeResponse updateCover(Long userId, String url) {
        if (url == null || !url.startsWith("/uploads/")) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "背景图地址不合法");
        }
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId).set(UserProfile::getCoverUrl, url));
        return getMe(userId);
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

    private List<Long> resolveTagIds(Long userId, List<Long> tagIds, List<String> customTags) {
        int rawCount = (tagIds == null ? 0 : tagIds.size()) + (customTags == null ? 0 : customTags.size());
        if (rawCount > 30) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID, "一次提交的标签过多");
        }
        LinkedHashSet<Long> ids = new LinkedHashSet<>();
        if (tagIds != null) {
            for (Long id : tagIds) {
                if (id == null) {
                    continue;
                }
                if (tagMapper.selectById(id) == null) {
                    throw new BusinessException(ErrorCode.BAD_REQUEST, "标签不存在");
                }
                ids.add(id);
            }
        }
        if (customTags != null) {
            for (String raw : customTags) {
                if (raw == null || raw.isBlank()) {
                    continue;
                }
                ids.add(tagService.findOrCreateCustom(userId, raw).id());
            }
        }
        return new ArrayList<>(ids);
    }

    private void replaceTags(Long userId, List<Long> tagIds) {
        userTagMapper.delete(new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, userId));
        for (Long tagId : tagIds) {
            UserTag link = new UserTag();
            link.setUserId(userId);
            link.setTagId(tagId);
            userTagMapper.insert(link);
        }
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.strip();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
