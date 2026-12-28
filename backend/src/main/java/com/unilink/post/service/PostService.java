package com.unilink.post.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.ratelimit.RateLimiter;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.friend.service.RelationService;
import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.service.NotificationService;
import com.unilink.post.PostVisibility;
import com.unilink.post.dto.AdminPostItem;
import com.unilink.post.dto.AdminPostSummary;
import com.unilink.post.dto.CreatePostRequest;
import com.unilink.post.dto.FavoriteStatusResponse;
import com.unilink.post.dto.LikeStatusResponse;
import com.unilink.post.dto.PostCard;
import com.unilink.post.dto.PostDetail;
import com.unilink.post.dto.PostInteractionRow;
import com.unilink.post.entity.Post;
import com.unilink.post.entity.PostFavorite;
import com.unilink.post.entity.PostImage;
import com.unilink.post.entity.PostLike;
import com.unilink.post.entity.PostVisibleUser;
import com.unilink.post.mapper.PostFavoriteMapper;
import com.unilink.post.mapper.PostImageMapper;
import com.unilink.post.mapper.PostLikeMapper;
import com.unilink.post.mapper.PostMapper;
import com.unilink.post.mapper.PostVisibleUserMapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.user.dto.AdminUserBrief;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserAdminService;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.user.service.UserService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class PostService {

    private static final Logger log = LoggerFactory.getLogger(PostService.class);
    private static final Duration FEED_CACHE_TTL = Duration.ofSeconds(30);
    private static final TypeReference<PageResult<PostCard>> POST_CARD_PAGE_TYPE = new TypeReference<>() {};

    private static final int MAX_CONTENT_LENGTH = 2000;
    private static final int MAX_IMAGE_COUNT = 9;
    private static final int MAX_IMAGE_URL_LENGTH = 255;
    private static final int DAILY_POST_LIMIT = 50;

    private final PostMapper postMapper;
    private final PostImageMapper postImageMapper;
    private final PostVisibleUserMapper postVisibleUserMapper;
    private final PostLikeMapper postLikeMapper;
    private final PostFavoriteMapper postFavoriteMapper;
    private final PostAccessService postAccessService;
    private final FeedCacheEvictor feedCacheEvictor;
    private final RelationService relationService;
    private final UserService userService;
    private final UserAdminService userAdminService;
    private final UserCardAssembler userCardAssembler;
    private final NotificationService notificationService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final RateLimiter rateLimiter;
    private final StringRedisTemplate redis;
    private final ObjectMapper objectMapper;

    public PostService(PostMapper postMapper,
                       PostImageMapper postImageMapper,
                       PostVisibleUserMapper postVisibleUserMapper,
                       PostLikeMapper postLikeMapper,
                       PostFavoriteMapper postFavoriteMapper,
                       PostAccessService postAccessService,
                       FeedCacheEvictor feedCacheEvictor,
                       RelationService relationService,
                       UserService userService,
                       UserAdminService userAdminService,
                       UserCardAssembler userCardAssembler,
                       NotificationService notificationService,
                       SensitiveWordFilter sensitiveWordFilter,
                       RateLimiter rateLimiter,
                       StringRedisTemplate redis,
                       ObjectMapper objectMapper) {
        this.postMapper = postMapper;
        this.postImageMapper = postImageMapper;
        this.postVisibleUserMapper = postVisibleUserMapper;
        this.postLikeMapper = postLikeMapper;
        this.postFavoriteMapper = postFavoriteMapper;
        this.postAccessService = postAccessService;
        this.feedCacheEvictor = feedCacheEvictor;
        this.relationService = relationService;
        this.userService = userService;
        this.userAdminService = userAdminService;
        this.userCardAssembler = userCardAssembler;
        this.notificationService = notificationService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.rateLimiter = rateLimiter;
        this.redis = redis;
        this.objectMapper = objectMapper;
    }

    @Transactional
    public PostDetail create(Long userId, CreatePostRequest req) {
        rateLimiter.checkDailyUtc("post", userId, DAILY_POST_LIMIT, ErrorCode.DAILY_LIMIT);

        String content = req.content() == null ? "" : req.content().strip();
        if (!content.isEmpty()) {
            sensitiveWordFilter.check(content);
            if (content.length() > MAX_CONTENT_LENGTH) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "动态内容不能超过 2000 字");
            }
        }

        List<String> images = validateImages(req.imageUrls());
        if (content.isEmpty() && images.isEmpty()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文字和图片至少填写一项");
        }

        PostVisibility visibility = PostVisibility.parse(req.visibility());
        Set<Long> visibleFriends = Set.of();
        if (visibility == PostVisibility.PARTIAL) {
            visibleFriends = relationService.retainFriends(userId, req.visibleUserIds());
            if (visibleFriends.isEmpty()) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "部分好友可见至少需选择 1 位当前好友");
            }
        }

        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);
        if (req.expiresAt() != null && !req.expiresAt().isAfter(nowUtc)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "过期时间必须晚于当前时间");
        }

        Post post = new Post();
        post.setAuthorId(userId);
        post.setContent(content);
        post.setVisibility(visibility.name());
        post.setExpiresAt(req.expiresAt());
        post.setLikeCount(0);
        post.setCommentCount(0);
        post.setFavoriteCount(0);
        post.setDeleted(false);
        post.setCreatedAt(nowUtc);
        post.setUpdatedAt(nowUtc);
        postMapper.insert(post);

        for (int i = 0; i < images.size(); i++) {
            PostImage img = new PostImage();
            img.setPostId(post.getId());
            img.setUrl(images.get(i));
            img.setSortOrder(i);
            postImageMapper.insert(img);
        }

        for (Long friendId : visibleFriends) {
            PostVisibleUser vu = new PostVisibleUser();
            vu.setPostId(post.getId());
            vu.setUserId(friendId);
            postVisibleUserMapper.insert(vu);
        }

        feedCacheEvictor.evictAll();
        UserCard author = userCardAssembler.assembleCard(userId);
        return toDetail(post, author, images, false, false, userId, nowUtc);
    }

    @Transactional
    public void delete(Long userId, Long postId) {
        Post post = postMapper.selectById(postId);
        if (post == null || Boolean.TRUE.equals(post.getDeleted()) || !userId.equals(post.getAuthorId())) {
            throw new BusinessException(ErrorCode.POST_NOT_FOUND);
        }
        postMapper.update(null, new LambdaUpdateWrapper<Post>()
                .eq(Post::getId, postId)
                .eq(Post::getDeleted, false)
                .set(Post::getDeleted, true)
                .set(Post::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
        feedCacheEvictor.evictAll();
    }

    public PostDetail getDetail(Long viewerId, Long postId) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        UserCard author = userCardAssembler.assembleCard(post.getAuthorId());
        List<String> images = loadImages(List.of(post.getId())).getOrDefault(post.getId(), List.of());
        boolean liked = loadLikedPostIds(viewerId, List.of(post.getId())).contains(post.getId());
        boolean favorited = loadFavoritedPostIds(viewerId, List.of(post.getId())).contains(post.getId());
        return toDetail(post, author, images, liked, favorited, viewerId, LocalDateTime.now(ZoneOffset.UTC));
    }

    public PageResult<PostCard> listFeed(Long viewerId, Integer page, Integer pageSize) {
        Page<Post> p = PageUtils.of(page, pageSize);
        boolean cacheable = p.getCurrent() == 1L && p.getSize() == 20L;
        String cacheKey = cacheable ? feedCacheEvictor.page1CacheKey(viewerId) : null;
        if (cacheKey != null) {
            String cached = redis.opsForValue().get(cacheKey);
            if (cached != null) {
                try {
                    return applyCachedStats(objectMapper.readValue(cached, POST_CARD_PAGE_TYPE));
                } catch (Exception e) {
                    log.warn("读取动态流首页缓存失败，降级查库: {}", e.getMessage());
                }
            }
        }
        IPage<Post> result = postMapper.selectFeed(p, viewerId);
        PageResult<PostCard> pageResult = PageUtils.result(
                result, assembleCards(result.getRecords(), viewerId, Map.of(), Map.of()));
        if (cacheKey != null) {
            try {
                redis.opsForValue().set(cacheKey, objectMapper.writeValueAsString(pageResult), FEED_CACHE_TTL);
            } catch (Exception e) {
                log.warn("写入动态流首页缓存失败: {}", e.getMessage());
            }
        }
        return pageResult;
    }

    public PageResult<PostCard> listUserHomePosts(Long authorId, Long viewerId, Integer page, Integer pageSize) {
        Page<Post> p = PageUtils.of(page, pageSize == null ? 10 : pageSize);
        IPage<Post> result = postMapper.selectUserHomePosts(p, authorId, viewerId);
        return PageUtils.result(result, assembleCards(result.getRecords(), viewerId, Map.of(), Map.of()));
    }

    @Transactional
    public LikeStatusResponse like(Long viewerId, Long postId) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        int inserted = postLikeMapper.insertIgnore(postId, viewerId);
        if (inserted == 1) {
            postMapper.incrementLikeCount(postId);
            String actor = userService.getNickname(viewerId);
            notificationService.create(post.getAuthorId(), NotificationType.POST_LIKE, viewerId,
                    TargetType.POST, postId, actor + " 赞了你的动态");
        }
        Post latest = postMapper.selectById(postId);
        int latestCount = safeInt(latest == null ? 0 : latest.getLikeCount());
        if (inserted == 1) {
            feedCacheEvictor.updatePostLikeCount(postId, latestCount);
            feedCacheEvictor.evict(viewerId);
        }
        return new LikeStatusResponse(true, latestCount);
    }

    @Transactional
    public LikeStatusResponse unlike(Long viewerId, Long postId) {
        postAccessService.requireVisiblePost(postId, viewerId);
        int deleted = postLikeMapper.deleteByPostAndUser(postId, viewerId);
        if (deleted == 1) {
            postMapper.decrementLikeCount(postId);
        }
        Post latest = postMapper.selectById(postId);
        int latestCount = safeInt(latest == null ? 0 : latest.getLikeCount());
        if (deleted == 1) {
            feedCacheEvictor.updatePostLikeCount(postId, latestCount);
            feedCacheEvictor.evict(viewerId);
        }
        return new LikeStatusResponse(false, latestCount);
    }

    @Transactional
    public FavoriteStatusResponse favorite(Long viewerId, Long postId) {
        Post post = postAccessService.requireVisiblePost(postId, viewerId);
        int inserted = postFavoriteMapper.insertIgnore(postId, viewerId);
        if (inserted == 1) {
            postMapper.incrementFavoriteCount(postId);
            String actor = userService.getNickname(viewerId);
            notificationService.create(post.getAuthorId(), NotificationType.POST_FAVORITE, viewerId,
                    TargetType.POST, postId, actor + " 收藏了你的动态");
        }
        Post latest = postMapper.selectById(postId);
        int latestCount = safeInt(latest == null ? 0 : latest.getFavoriteCount());
        if (inserted == 1) {
            feedCacheEvictor.updatePostFavoriteCount(postId, latestCount);
            feedCacheEvictor.evict(viewerId);
        }
        return new FavoriteStatusResponse(true, latestCount);
    }

    @Transactional
    public FavoriteStatusResponse unfavorite(Long viewerId, Long postId) {
        postAccessService.requireVisiblePost(postId, viewerId);
        int deleted = postFavoriteMapper.deleteByPostAndUser(postId, viewerId);
        if (deleted == 1) {
            postMapper.decrementFavoriteCount(postId);
        }
        Post latest = postMapper.selectById(postId);
        int latestCount = safeInt(latest == null ? 0 : latest.getFavoriteCount());
        if (deleted == 1) {
            feedCacheEvictor.updatePostFavoriteCount(postId, latestCount);
            feedCacheEvictor.evict(viewerId);
        }
        return new FavoriteStatusResponse(false, latestCount);
    }

    private PageResult<PostCard> applyCachedStats(PageResult<PostCard> pageResult) {
        List<PostCard> items = pageResult.list();
        if (items == null || items.isEmpty()) {
            return pageResult;
        }
        List<Long> postIds = items.stream().map(PostCard::id).toList();
        Map<Long, FeedCacheEvictor.PostStatsOverlay> statsMap = feedCacheEvictor.loadPostStats(postIds);
        if (statsMap.isEmpty()) {
            return pageResult;
        }
        List<PostCard> updated = new ArrayList<>(items.size());
        for (PostCard card : items) {
            FeedCacheEvictor.PostStatsOverlay overlay = statsMap.get(card.id());
            if (overlay == null) {
                updated.add(card);
            } else {
                updated.add(new PostCard(
                        card.id(),
                        card.author(),
                        card.content(),
                        card.images(),
                        card.visibility(),
                        card.expiresAt(),
                        card.createdAt(),
                        overlay.likeCount() != null ? overlay.likeCount() : card.likeCount(),
                        overlay.favoriteCount() != null ? overlay.favoriteCount() : card.favoriteCount(),
                        overlay.commentCount() != null ? overlay.commentCount() : card.commentCount(),
                        card.liked(),
                        card.favorited(),
                        card.isAuthor(),
                        card.expired(),
                        card.likedAt(),
                        card.favoritedAt()
                ));
            }
        }
        return new PageResult<>(updated, pageResult.total(), pageResult.page(), pageResult.pageSize());
    }

    public PageResult<PostCard> listMyPosts(Long userId, Integer page, Integer pageSize) {
        Page<Post> p = PageUtils.of(page, pageSize);
        IPage<Post> result = postMapper.selectPage(p, new LambdaQueryWrapper<Post>()
                .eq(Post::getAuthorId, userId)
                .eq(Post::getDeleted, false)
                .orderByDesc(Post::getCreatedAt)
                .orderByDesc(Post::getId));
        return PageUtils.result(result, assembleCards(result.getRecords(), userId, Map.of(), Map.of()));
    }

    public PageResult<PostCard> listLikedPosts(Long userId, Integer page, Integer pageSize) {
        Page<PostInteractionRow> p = PageUtils.of(page, pageSize);
        IPage<PostInteractionRow> result = postMapper.selectLikedPosts(p, userId);
        return mapInteractionPage(result, userId, true);
    }

    public PageResult<PostCard> listFavoritedPosts(Long userId, Integer page, Integer pageSize) {
        Page<PostInteractionRow> p = PageUtils.of(page, pageSize);
        IPage<PostInteractionRow> result = postMapper.selectFavoritedPosts(p, userId);
        return mapInteractionPage(result, userId, false);
    }

    public long countActivePosts() {
        Long count = postMapper.selectCount(new LambdaQueryWrapper<Post>().eq(Post::getDeleted, false));
        return count == null ? 0L : count;
    }

    public AdminPostSummary getAdminPostSummary(Long postId) {
        if (postId == null) {
            return null;
        }
        Post post = postMapper.selectById(postId);
        if (post == null) {
            return null;
        }
        return new AdminPostSummary(post.getId(), post.getAuthorId(), post.getContent(), Boolean.TRUE.equals(post.getDeleted()));
    }

    public Map<Long, AdminPostSummary> getAdminPostSummaryMap(Collection<Long> postIds) {
        if (postIds == null || postIds.isEmpty()) {
            return Map.of();
        }
        Set<Long> uniqueIds = postIds.stream().filter(id -> id != null).collect(Collectors.toCollection(LinkedHashSet::new));
        if (uniqueIds.isEmpty()) {
            return Map.of();
        }
        return postMapper.selectBatchIds(uniqueIds).stream()
                .collect(Collectors.toMap(
                        Post::getId,
                        p -> new AdminPostSummary(p.getId(), p.getAuthorId(), p.getContent(), Boolean.TRUE.equals(p.getDeleted()))
                ));
    }

    @Transactional
    public Long deleteByAdmin(Long postId) {
        Post post = postMapper.selectById(postId);
        if (post == null) {
            throw new BusinessException(ErrorCode.POST_NOT_FOUND);
        }
        if (!Boolean.TRUE.equals(post.getDeleted())) {
            postMapper.update(null, new LambdaUpdateWrapper<Post>()
                    .eq(Post::getId, postId)
                    .eq(Post::getDeleted, false)
                    .set(Post::getDeleted, true)
                    .set(Post::getUpdatedAt, LocalDateTime.now(ZoneOffset.UTC)));
            feedCacheEvictor.evictAll();
        }
        return post.getAuthorId();
    }

    public PageResult<AdminPostItem> listPostsForAdmin(String rawKeyword, Boolean deleted, Integer page, Integer pageSize) {
        String keyword = null;
        if (rawKeyword != null && !rawKeyword.isBlank()) {
            keyword = rawKeyword.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
        }
        Page<Post> p = PageUtils.of(page, pageSize);
        IPage<Post> result = postMapper.selectAdminPosts(p, keyword, deleted);
        List<Post> posts = result.getRecords();
        if (posts.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        List<Long> postIds = posts.stream().map(Post::getId).toList();
        Set<Long> authorIds = posts.stream().map(Post::getAuthorId).collect(Collectors.toSet());
        Map<Long, List<String>> imagesMap = loadImages(postIds);
        Map<Long, AdminUserBrief> authorMap = userAdminService.getUserBriefMap(authorIds);
        List<AdminPostItem> items = new ArrayList<>(posts.size());
        for (Post post : posts) {
            AdminUserBrief author = authorMap.get(post.getAuthorId());
            items.add(new AdminPostItem(
                    post.getId(),
                    post.getAuthorId(),
                    author == null ? null : author.username(),
                    author == null ? null : author.nickname(),
                    author == null ? null : author.avatarUrl(),
                    author == null ? null : author.status(),
                    post.getContent(),
                    imagesMap.getOrDefault(post.getId(), List.of()),
                    post.getVisibility(),
                    safeInt(post.getLikeCount()),
                    safeInt(post.getCommentCount()),
                    safeInt(post.getFavoriteCount()),
                    Boolean.TRUE.equals(post.getDeleted()),
                    post.getExpiresAt(),
                    post.getCreatedAt()
            ));
        }
        return PageUtils.result(result, items);
    }

    protected PageResult<PostCard> mapInteractionPage(IPage<PostInteractionRow> page, Long viewerId, boolean isLike) {
        List<PostInteractionRow> rows = page.getRecords();
        if (rows.isEmpty()) {
            return PageUtils.result(page, List.of());
        }
        List<Post> posts = new ArrayList<>(rows.size());
        Map<Long, LocalDateTime> likedAtMap = new HashMap<>();
        Map<Long, LocalDateTime> favoritedAtMap = new HashMap<>();
        for (PostInteractionRow row : rows) {
            posts.add(toPostEntity(row));
            if (isLike && row.getLikedAt() != null) {
                likedAtMap.put(row.getId(), row.getLikedAt());
            } else if (!isLike && row.getFavoritedAt() != null) {
                favoritedAtMap.put(row.getId(), row.getFavoritedAt());
            }
        }
        return PageUtils.result(page, assembleCards(posts, viewerId, likedAtMap, favoritedAtMap));
    }

    protected List<PostCard> assembleCards(List<Post> posts, Long viewerId,
                                           Map<Long, LocalDateTime> likedAtMap,
                                           Map<Long, LocalDateTime> favoritedAtMap) {
        if (posts == null || posts.isEmpty()) {
            return List.of();
        }
        List<Long> postIds = posts.stream().map(Post::getId).toList();
        Set<Long> authorIds = posts.stream().map(Post::getAuthorId).collect(Collectors.toSet());
        Map<Long, UserCard> authorMap = userCardAssembler.assembleCardMap(authorIds);
        Map<Long, List<String>> imagesMap = loadImages(postIds);
        Set<Long> likedIds = loadLikedPostIds(viewerId, postIds);
        Set<Long> favoritedIds = loadFavoritedPostIds(viewerId, postIds);
        LocalDateTime nowUtc = LocalDateTime.now(ZoneOffset.UTC);

        List<PostCard> cards = new ArrayList<>(posts.size());
        for (Post post : posts) {
            cards.add(new PostCard(
                    post.getId(),
                    authorMap.get(post.getAuthorId()),
                    post.getContent(),
                    imagesMap.getOrDefault(post.getId(), List.of()),
                    post.getVisibility(),
                    post.getExpiresAt(),
                    post.getCreatedAt(),
                    safeInt(post.getLikeCount()),
                    safeInt(post.getFavoriteCount()),
                    safeInt(post.getCommentCount()),
                    likedIds.contains(post.getId()),
                    favoritedIds.contains(post.getId()),
                    viewerId != null && viewerId.equals(post.getAuthorId()),
                    isExpired(post, nowUtc),
                    likedAtMap.get(post.getId()),
                    favoritedAtMap.get(post.getId())
            ));
        }
        return cards;
    }

    protected PostDetail toDetail(Post post, UserCard author, List<String> images,
                                  boolean liked, boolean favorited, Long viewerId, LocalDateTime nowUtc) {
        return new PostDetail(
                post.getId(),
                author,
                post.getContent(),
                images,
                post.getVisibility(),
                post.getExpiresAt(),
                post.getCreatedAt(),
                safeInt(post.getLikeCount()),
                safeInt(post.getFavoriteCount()),
                safeInt(post.getCommentCount()),
                liked,
                favorited,
                viewerId != null && viewerId.equals(post.getAuthorId()),
                isExpired(post, nowUtc)
        );
    }

    protected Map<Long, List<String>> loadImages(List<Long> postIds) {
        if (postIds.isEmpty()) {
            return Map.of();
        }
        List<PostImage> rows = postImageMapper.selectList(
                new LambdaQueryWrapper<PostImage>().in(PostImage::getPostId, postIds));
        if (rows.isEmpty()) {
            return Map.of();
        }
        rows.sort(Comparator.comparingInt(img -> img.getSortOrder() == null ? 0 : img.getSortOrder()));
        Map<Long, List<String>> map = new HashMap<>();
        for (PostImage row : rows) {
            map.computeIfAbsent(row.getPostId(), k -> new ArrayList<>()).add(row.getUrl());
        }
        return map;
    }

    protected Set<Long> loadLikedPostIds(Long viewerId, List<Long> postIds) {
        if (viewerId == null || postIds.isEmpty()) {
            return Set.of();
        }
        return postLikeMapper.selectList(new LambdaQueryWrapper<PostLike>()
                        .eq(PostLike::getUserId, viewerId)
                        .in(PostLike::getPostId, postIds))
                .stream()
                .map(PostLike::getPostId)
                .collect(Collectors.toCollection(HashSet::new));
    }

    protected Set<Long> loadFavoritedPostIds(Long viewerId, List<Long> postIds) {
        if (viewerId == null || postIds.isEmpty()) {
            return Set.of();
        }
        return postFavoriteMapper.selectList(new LambdaQueryWrapper<PostFavorite>()
                        .eq(PostFavorite::getUserId, viewerId)
                        .in(PostFavorite::getPostId, postIds))
                .stream()
                .map(PostFavorite::getPostId)
                .collect(Collectors.toCollection(HashSet::new));
    }

    private List<String> validateImages(List<String> rawUrls) {
        if (rawUrls == null || rawUrls.isEmpty()) {
            return List.of();
        }
        if (rawUrls.size() > MAX_IMAGE_COUNT) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "最多只能上传 9 张图片");
        }
        List<String> validated = new ArrayList<>(rawUrls.size());
        for (String raw : rawUrls) {
            if (raw == null || raw.isBlank()) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "图片地址不合法");
            }
            String url = raw.strip();
            if (url.length() > MAX_IMAGE_URL_LENGTH || !url.startsWith("/uploads/") || url.contains("..")) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "图片地址不合法");
            }
            validated.add(url);
        }
        return validated;
    }

    private static Post toPostEntity(PostInteractionRow row) {
        Post post = new Post();
        post.setId(row.getId());
        post.setAuthorId(row.getAuthorId());
        post.setContent(row.getContent());
        post.setVisibility(row.getVisibility());
        post.setExpiresAt(row.getExpiresAt());
        post.setLikeCount(row.getLikeCount());
        post.setCommentCount(row.getCommentCount());
        post.setFavoriteCount(row.getFavoriteCount());
        post.setDeleted(row.getDeleted());
        post.setCreatedAt(row.getCreatedAt());
        post.setUpdatedAt(row.getUpdatedAt());
        return post;
    }

    private static int safeInt(Integer value) {
        return value == null ? 0 : value;
    }

    private static boolean isExpired(Post post, LocalDateTime nowUtc) {
        return post.getExpiresAt() != null && !post.getExpiresAt().isAfter(nowUtc);
    }
}
