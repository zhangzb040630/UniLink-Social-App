package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.recommend.service.RecommendCache;
import com.unilink.user.dto.AdminTagItem;
import com.unilink.user.dto.AdminTagRow;
import com.unilink.user.dto.TagDto;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserQueryMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.List;

@Service
public class TagService {

    private final TagMapper tagMapper;
    private final UserTagMapper userTagMapper;
    private final UserQueryMapper userQueryMapper;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final RecommendCache recommendCache;
    private final TransactionTemplate requiresNew;

    public TagService(TagMapper tagMapper,
                      UserTagMapper userTagMapper,
                      UserQueryMapper userQueryMapper,
                      SensitiveWordFilter sensitiveWordFilter,
                      RecommendCache recommendCache,
                      PlatformTransactionManager transactionManager) {
        this.tagMapper = tagMapper;
        this.userTagMapper = userTagMapper;
        this.userQueryMapper = userQueryMapper;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.recommendCache = recommendCache;
        this.requiresNew = new TransactionTemplate(transactionManager);
        this.requiresNew.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    public List<TagDto> list(String keyword) {
        LambdaQueryWrapper<Tag> qw = new LambdaQueryWrapper<>();
        if (keyword != null && !keyword.isBlank()) {
            qw.like(Tag::getName, keyword.strip());
        }
        qw.orderByDesc(Tag::getIsPreset).orderByAsc(Tag::getId);
        return tagMapper.selectList(qw).stream().map(this::toDto).toList();
    }

    public TagDto findOrCreateCustom(Long userId, String rawName) {
        String name = rawName == null ? "" : rawName.strip();
        if (name.length() < 2 || name.length() > 10) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "自定义标签需为 2-10 个字");
        }
        sensitiveWordFilter.check(name);
        Tag existing = tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, name));
        if (existing != null) {
            return toDto(existing);
        }
        Tag tag = new Tag();
        tag.setName(name);
        tag.setCategory("CUSTOM");
        tag.setIsPreset(false);
        tag.setCreatedBy(userId);
        try {
            tagMapper.insert(tag);
        } catch (DuplicateKeyException e) {
            tag = requiresNew.execute(status ->
                    tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, name)));
            if (tag == null) {
                throw new BusinessException(ErrorCode.CONFLICT, "标签创建冲突，请重试");
            }
        }
        return toDto(tag);
    }

    public TagDto createCustom(Long userId, String rawName) {
        return findOrCreateCustom(userId, rawName);
    }

    public boolean existsById(Long tagId) {
        return tagId != null && tagMapper.selectById(tagId) != null;
    }

    public PageResult<AdminTagItem> listTagsForAdmin(Boolean onlyCustom, String rawKeyword,
                                                     Integer page, Integer pageSize) {
        boolean customOnly = onlyCustom == null || onlyCustom;
        String keyword = null;
        if (rawKeyword != null && !rawKeyword.isBlank()) {
            keyword = rawKeyword.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
        }
        Page<AdminTagRow> p = PageUtils.of(page, pageSize);
        IPage<AdminTagRow> result = userQueryMapper.selectAdminTags(p, customOnly, keyword);
        List<AdminTagItem> items = result.getRecords().stream()
                .map(row -> new AdminTagItem(
                        row.getId(),
                        row.getName(),
                        row.getCategory(),
                        Boolean.TRUE.equals(row.getIsPreset()),
                        row.getCreatedBy(),
                        row.getCreatorNickname(),
                        row.getUserCount() == null ? 0L : row.getUserCount(),
                        row.getCreatedAt()
                ))
                .toList();
        return PageUtils.result(result, items);
    }

    @Transactional
    public void deleteCustomTag(Long tagId) {
        Tag tag = tagMapper.selectById(tagId);
        if (tag == null) {
            throw new BusinessException(ErrorCode.TAG_NOT_FOUND);
        }
        if (Boolean.TRUE.equals(tag.getIsPreset())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "预设标签不可删除");
        }
        List<Long> affectedUserIds = userTagMapper.selectList(
                        new LambdaQueryWrapper<UserTag>().eq(UserTag::getTagId, tagId))
                .stream()
                .map(UserTag::getUserId)
                .distinct()
                .toList();
        userTagMapper.delete(new LambdaQueryWrapper<UserTag>().eq(UserTag::getTagId, tagId));
        tagMapper.deleteById(tagId);
        for (Long userId : affectedUserIds) {
            recommendCache.evict(userId);
        }
    }

    private TagDto toDto(Tag t) {
        return new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset()));
    }
}
