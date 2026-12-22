package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.user.dto.TagDto;
import com.unilink.user.entity.Tag;
import com.unilink.user.mapper.TagMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.List;

@Service
public class TagService {

    private final TagMapper tagMapper;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final TransactionTemplate requiresNew;

    public TagService(TagMapper tagMapper, SensitiveWordFilter sensitiveWordFilter,
                      PlatformTransactionManager transactionManager) {
        this.tagMapper = tagMapper;
        this.sensitiveWordFilter = sensitiveWordFilter;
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

    private TagDto toDto(Tag t) {
        return new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset()));
    }
}
