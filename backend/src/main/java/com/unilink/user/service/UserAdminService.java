package com.unilink.user.service;

import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.user.dto.AdminUserBrief;
import com.unilink.user.dto.AdminUserItem;
import com.unilink.user.dto.AdminUserRow;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserQueryMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.Period;
import java.time.ZoneOffset;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class UserAdminService {

    private static final Set<String> VALID_STATUSES = Set.of("ACTIVE", "BANNED");

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserQueryMapper userQueryMapper;

    public UserAdminService(UserMapper userMapper,
                            UserProfileMapper userProfileMapper,
                            UserQueryMapper userQueryMapper) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userQueryMapper = userQueryMapper;
    }

    public PageResult<AdminUserItem> listUsersForAdmin(String rawKeyword, String rawStatus,
                                                       Integer page, Integer pageSize) {
        String status = null;
        if (rawStatus != null && !rawStatus.isBlank()) {
            status = rawStatus.strip().toUpperCase(Locale.ROOT);
            if (!VALID_STATUSES.contains(status)) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "status 仅支持 ACTIVE 或 BANNED");
            }
        }
        String keyword = null;
        if (rawKeyword != null && !rawKeyword.isBlank()) {
            keyword = escapeLike(rawKeyword.strip());
        }
        Page<AdminUserRow> p = PageUtils.of(page, pageSize);
        IPage<AdminUserRow> result = userQueryMapper.selectAdminUsers(p, keyword, status);
        LocalDate todayUtc = LocalDate.now(ZoneOffset.UTC);
        List<AdminUserItem> items = result.getRecords().stream()
                .map(row -> new AdminUserItem(
                        row.getId(),
                        row.getUsername(),
                        row.getNickname() == null || row.getNickname().isBlank() ? row.getUsername() : row.getNickname(),
                        row.getAvatarUrl(),
                        row.getGender(),
                        row.getBirthday(),
                        calcAge(row.getBirthday(), todayUtc),
                        row.getCity(),
                        row.getPhone(),
                        row.getEmail(),
                        row.getRole(),
                        row.getStatus(),
                        Boolean.TRUE.equals(row.getOnboardingDone()),
                        row.getLastActiveAt(),
                        row.getCreatedAt()
                ))
                .toList();
        return PageUtils.result(result, items);
    }

    public Map<Long, AdminUserBrief> getUserBriefMap(Collection<Long> userIds) {
        if (userIds == null || userIds.isEmpty()) {
            return Map.of();
        }
        Set<Long> uniqueIds = userIds.stream()
                .filter(id -> id != null)
                .collect(Collectors.toCollection(LinkedHashSet::new));
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        Map<Long, User> users = userMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(User::getId, u -> u));
        Map<Long, UserProfile> profiles = userProfileMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(UserProfile::getUserId, p -> p));
        Map<Long, AdminUserBrief> result = new HashMap<>();
        for (Long id : uniqueIds) {
            User user = users.get(id);
            if (user == null) {
                continue;
            }
            UserProfile profile = profiles.get(id);
            String nickname = (profile != null && profile.getNickname() != null && !profile.getNickname().isBlank())
                    ? profile.getNickname()
                    : user.getUsername();
            String avatarUrl = profile == null ? null : profile.getAvatarUrl();
            result.put(id, new AdminUserBrief(id, user.getUsername(), nickname, avatarUrl, user.getStatus()));
        }
        return result;
    }

    private static Integer calcAge(LocalDate birthday, LocalDate todayUtc) {
        if (birthday == null || birthday.isAfter(todayUtc)) {
            return null;
        }
        return Period.between(birthday, todayUtc).getYears();
    }

    private static String escapeLike(String input) {
        return input.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }
}
