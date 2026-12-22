package com.unilink.user.service;

import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.friend.dto.UserRelation;
import com.unilink.friend.service.RelationService;
import com.unilink.post.dto.PostCard;
import com.unilink.post.service.PostService;
import com.unilink.user.dto.ProfileSearchRequest;
import com.unilink.user.dto.SearchTagItem;
import com.unilink.user.dto.SearchUserItem;
import com.unilink.user.dto.UserCard;
import com.unilink.user.dto.UserHomeResponse;
import com.unilink.user.mapper.UserQueryMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

@Service
public class UserQueryService {

    private static final Set<String> VALID_GENDERS = Set.of("MALE", "FEMALE", "UNKNOWN");
    private static final int MAX_ONLINE_QUERY_SIZE = 100;

    private final UserQueryMapper userQueryMapper;
    private final UserService userService;
    private final TagService tagService;
    private final UserCardAssembler userCardAssembler;
    private final RelationService relationService;
    private final PostService postService;

    public UserQueryService(UserQueryMapper userQueryMapper,
                            UserService userService,
                            TagService tagService,
                            UserCardAssembler userCardAssembler,
                            RelationService relationService,
                            PostService postService) {
        this.userQueryMapper = userQueryMapper;
        this.userService = userService;
        this.tagService = tagService;
        this.userCardAssembler = userCardAssembler;
        this.relationService = relationService;
        this.postService = postService;
    }

    public PageResult<UserCard> searchPlaza(Long viewerId, ProfileSearchRequest req) {
        String gender = null;
        if (req.gender() != null && !req.gender().isBlank()) {
            gender = req.gender().strip().toUpperCase(Locale.ROOT);
            if (!VALID_GENDERS.contains(gender)) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "性别筛选参数不合法");
            }
        }
        if (req.ageMin() != null && req.ageMin() < 0) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "最小年龄不能为负数");
        }
        if (req.ageMax() != null && req.ageMax() < 0) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "最大年龄不能为负数");
        }
        if (req.ageMin() != null && req.ageMax() != null && req.ageMin() > req.ageMax()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "最小年龄不能大于最大年龄");
        }
        LocalDate todayUtc = LocalDate.now(ZoneOffset.UTC);
        LocalDate birthdayMax = req.ageMin() == null ? null : todayUtc.minusYears(req.ageMin());
        LocalDate birthdayMin = req.ageMax() == null ? null : todayUtc.minusYears(req.ageMax() + 1L).plusDays(1);

        String city = trimToNull(req.city());
        String keywordRaw = trimToNull(req.keyword());
        String keyword = keywordRaw == null ? null : escapeLike(keywordRaw);
        List<Long> tagIds = req.tagIds() == null ? List.of() : req.tagIds().stream()
                .filter(id -> id != null && id > 0)
                .distinct()
                .toList();

        Page<Long> p = PageUtils.of(req.page(), req.pageSize());
        IPage<Long> result = userQueryMapper.selectPlazaUsers(
                p, viewerId, tagIds, gender, birthdayMin, birthdayMax, city, keyword);
        List<Long> ids = result.getRecords();
        if (ids.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(ids);
        List<UserCard> ordered = new ArrayList<>(ids.size());
        for (Long id : ids) {
            UserCard card = cardMap.get(id);
            if (card != null) {
                ordered.add(card);
            }
        }
        return PageUtils.result(result, ordered);
    }

    public UserHomeResponse getUserHome(Long viewerId, Long targetId, Integer page) {
        if (!userService.isActiveUser(targetId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (!viewerId.equals(targetId) && relationService.isBlockedEitherWay(viewerId, targetId)) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        UserCard profile = userCardAssembler.assembleFullProfileCard(targetId);
        if (profile == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        UserRelation relation = relationService.getRelation(viewerId, targetId);
        PageResult<PostCard> posts = postService.listUserHomePosts(targetId, viewerId, page, 10);
        return new UserHomeResponse(profile, relation.name(), posts);
    }

    public Map<Long, Boolean> getOnlineStatus(List<Long> ids) {
        if (ids == null || ids.isEmpty()) {
            return Map.of();
        }
        if (ids.size() > MAX_ONLINE_QUERY_SIZE) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "一次最多查询 100 位用户的在线状态");
        }
        return userCardAssembler.getOnlineMap(ids);
    }

    public List<Long> listRecommendCandidateIds(Long viewerId) {
        return userQueryMapper.selectRecommendCandidateIds(viewerId);
    }

    public PageResult<SearchUserItem> searchUsers(Long viewerId, String rawKeyword, Integer page, Integer pageSize) {
        String keyword = validateSearchKeyword(rawKeyword);
        Page<Long> p = PageUtils.of(page, pageSize);
        IPage<Long> result = userQueryMapper.selectSearchUserIds(p, viewerId, escapeLike(keyword));
        List<Long> ids = result.getRecords();
        if (ids.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        Map<Long, UserCard> cardMap = userCardAssembler.assembleCardMap(ids);
        List<SearchUserItem> items = new ArrayList<>(ids.size());
        for (Long id : ids) {
            UserCard card = cardMap.get(id);
            if (card != null) {
                items.add(new SearchUserItem(card, relationService.getRelation(viewerId, id).name()));
            }
        }
        return PageUtils.result(result, items);
    }

    public List<SearchTagItem> searchTags(String rawKeyword) {
        String keyword = validateSearchKeyword(rawKeyword);
        return userQueryMapper.selectSearchTags(escapeLike(keyword));
    }

    public PageResult<UserCard> listUsersByTag(Long viewerId, Long tagId, Integer page, Integer pageSize) {
        if (!tagService.existsById(tagId)) {
            throw new BusinessException(ErrorCode.TAG_NOT_FOUND);
        }
        return searchPlaza(viewerId, new ProfileSearchRequest(
                List.of(tagId), null, null, null, null, null, page, pageSize));
    }

    private static String validateSearchKeyword(String rawKeyword) {
        String keyword = rawKeyword == null ? "" : rawKeyword.strip();
        if (keyword.isEmpty() || keyword.length() > 30) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "搜索关键词需为 1-30 字");
        }
        return keyword;
    }

    private static String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.strip();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private static String escapeLike(String input) {
        return input.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }
}
