package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.user.dto.TagDto;
import com.unilink.user.dto.UserCard;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.Period;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class UserCardAssembler {

    private static final int CARD_TAG_LIMIT = 3;
    private static final String ONLINE_KEY_PREFIX = "ws:online:";

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserTagMapper userTagMapper;
    private final TagMapper tagMapper;
    private final StringRedisTemplate redis;

    public UserCardAssembler(UserMapper userMapper,
                             UserProfileMapper userProfileMapper,
                             UserTagMapper userTagMapper,
                             TagMapper tagMapper,
                             StringRedisTemplate redis) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userTagMapper = userTagMapper;
        this.tagMapper = tagMapper;
        this.redis = redis;
    }

    public UserCard assembleCard(Long userId) {
        if (userId == null) {
            return null;
        }
        return assembleCardMap(List.of(userId)).get(userId);
    }

    public UserCard assembleFullProfileCard(Long userId) {
        if (userId == null) {
            return null;
        }
        Map<Long, UserCard> map = assembleCards(List.of(userId), Integer.MAX_VALUE);
        return map.get(userId);
    }

    public Map<Long, UserCard> assembleCardMap(Collection<Long> userIds) {
        return assembleCards(userIds, CARD_TAG_LIMIT);
    }

    public Map<Long, UserCard> assembleFullCardMap(Collection<Long> userIds) {
        return assembleCards(userIds, Integer.MAX_VALUE);
    }

    public Map<Long, Boolean> getOnlineMap(Collection<Long> userIds) {
        Map<Long, Boolean> result = new LinkedHashMap<>();
        if (userIds == null || userIds.isEmpty()) {
            return result;
        }
        List<Long> uniqueIds = new ArrayList<>();
        for (Long id : new LinkedHashSet<>(userIds)) {
            if (id != null) {
                uniqueIds.add(id);
            }
        }
        if (uniqueIds.isEmpty()) {
            return result;
        }
        // 使用 Pipeline 批量 EXISTS，将 N 次 Redis 往返合并为 1 次
        List<Object> responses = redis.executePipelined((RedisCallback<Object>) connection -> {
            for (Long id : uniqueIds) {
                byte[] key = (ONLINE_KEY_PREFIX + id).getBytes(StandardCharsets.UTF_8);
                connection.keyCommands().exists(key);
            }
            return null;
        });
        for (int i = 0; i < uniqueIds.size(); i++) {
            Object raw = (responses != null && i < responses.size()) ? responses.get(i) : null;
            boolean online = Boolean.TRUE.equals(raw) || (raw instanceof Number n && n.longValue() > 0);
            result.put(uniqueIds.get(i), online);
        }
        return result;
    }

    private Map<Long, UserCard> assembleCards(Collection<Long> userIds, int tagLimit) {
        if (userIds == null || userIds.isEmpty()) {
            return Map.of();
        }
        Set<Long> uniqueIds = new LinkedHashSet<>();
        for (Long id : userIds) {
            if (id != null) {
                uniqueIds.add(id);
            }
        }
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        Map<Long, User> userMap = userMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));
        Map<Long, UserProfile> profileMap = userProfileMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(UserProfile::getUserId, Function.identity()));
        Map<Long, List<TagDto>> tagsMap = loadSortedTags(uniqueIds, tagLimit);
        Map<Long, Boolean> onlineMap = getOnlineMap(uniqueIds);
        LocalDate todayUtc = LocalDate.now(ZoneOffset.UTC);

        Map<Long, UserCard> result = new HashMap<>();
        for (Long id : uniqueIds) {
            User user = userMap.get(id);
            UserProfile profile = profileMap.get(id);
            if (user == null && profile == null) {
                continue;
            }
            String nickname = (profile != null && profile.getNickname() != null && !profile.getNickname().isBlank())
                    ? profile.getNickname()
                    : (user != null ? user.getUsername() : "");
            String avatarUrl = profile == null ? null : profile.getAvatarUrl();
            String coverUrl = profile == null ? null : profile.getCoverUrl();
            String gender = (profile == null || profile.getGender() == null) ? "UNKNOWN" : profile.getGender();
            Integer age = calculateAge(profile == null ? null : profile.getBirthday(), todayUtc);
            String city = profile == null ? null : profile.getCity();
            String school = profile == null ? null : profile.getSchool();
            String majorOrJob = profile == null ? null : profile.getMajorOrJob();
            String bio = profile == null ? null : profile.getBio();
            String currentStatus = profile == null ? null : profile.getCurrentStatus();
            List<TagDto> tags = tagsMap.getOrDefault(id, List.of());
            boolean online = onlineMap.getOrDefault(id, false);
            result.put(id, new UserCard(id, nickname, avatarUrl, coverUrl, gender, age, city, school,
                    majorOrJob, bio, currentStatus, tags, online));
        }
        return result;
    }

    private Map<Long, List<TagDto>> loadSortedTags(Set<Long> userIds, int tagLimit) {
        List<UserTag> links = userTagMapper.selectList(
                new LambdaQueryWrapper<UserTag>().in(UserTag::getUserId, userIds));
        if (links.isEmpty()) {
            return Map.of();
        }
        Set<Long> tagIds = links.stream().map(UserTag::getTagId).collect(Collectors.toSet());
        Map<Long, Tag> tagMap = tagMapper.selectBatchIds(tagIds).stream()
                .collect(Collectors.toMap(Tag::getId, Function.identity()));
        Map<Long, List<Tag>> grouped = new HashMap<>();
        for (UserTag link : links) {
            Tag tag = tagMap.get(link.getTagId());
            if (tag != null) {
                grouped.computeIfAbsent(link.getUserId(), k -> new ArrayList<>()).add(tag);
            }
        }
        Comparator<Tag> comparator = Comparator
                .comparing((Tag t) -> Boolean.TRUE.equals(t.getIsPreset())).reversed()
                .thenComparing(Tag::getId);
        Map<Long, List<TagDto>> result = new HashMap<>();
        for (Map.Entry<Long, List<Tag>> entry : grouped.entrySet()) {
            List<TagDto> sorted = entry.getValue().stream()
                    .sorted(comparator)
                    .limit(tagLimit)
                    .map(t -> new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset())))
                    .toList();
            result.put(entry.getKey(), sorted);
        }
        return result;
    }

    private static Integer calculateAge(LocalDate birthday, LocalDate todayUtc) {
        if (birthday == null) {
            return null;
        }
        return Math.max(0, Period.between(birthday, todayUtc).getYears());
    }
}
