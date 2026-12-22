package com.unilink.notification.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.unilink.common.api.PageResult;
import com.unilink.common.api.PageUtils;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.dto.NotificationDto;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import com.unilink.user.dto.UserCard;
import com.unilink.user.service.UserCardAssembler;
import com.unilink.ws.WsPusher;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class NotificationService {

    private static final int MAX_CONTENT_LENGTH = 255;

    private final NotificationMapper notificationMapper;
    private final ObjectProvider<WsPusher> wsPusherProvider;
    private final ObjectProvider<UserCardAssembler> userCardAssemblerProvider;

    public NotificationService(NotificationMapper notificationMapper,
                               ObjectProvider<WsPusher> wsPusherProvider,
                               ObjectProvider<UserCardAssembler> userCardAssemblerProvider) {
        this.notificationMapper = notificationMapper;
        this.wsPusherProvider = wsPusherProvider;
        this.userCardAssemblerProvider = userCardAssemblerProvider;
    }

    public void create(Long userId, NotificationType type, Long actorId,
                       TargetType targetType, Long targetId, String content) {
        if (userId == null || (actorId != null && actorId.equals(userId))) {
            return;
        }
        String safeContent = content == null ? "" : content;
        if (safeContent.length() > MAX_CONTENT_LENGTH) {
            safeContent = safeContent.substring(0, MAX_CONTENT_LENGTH);
        }
        Notification notification = new Notification();
        notification.setUserId(userId);
        notification.setType(type.name());
        notification.setActorId(actorId);
        notification.setTargetType(targetType == null ? null : targetType.name());
        notification.setTargetId(targetId);
        notification.setContent(safeContent);
        notification.setIsRead(false);
        notification.setCreatedAt(LocalDateTime.now(ZoneOffset.UTC));
        notificationMapper.insert(notification);

        WsPusher pusher = wsPusherProvider.getIfAvailable();
        if (pusher != null) {
            UserCardAssembler assembler = userCardAssemblerProvider.getIfAvailable();
            UserCard actor = (assembler != null && actorId != null) ? assembler.assembleCard(actorId) : null;
            pusher.pushNotification(userId, toDto(notification, actor));
        }
    }

    public PageResult<NotificationDto> list(Long userId, Integer page, Integer pageSize) {
        Page<Notification> p = PageUtils.of(page, pageSize);
        IPage<Notification> result = notificationMapper.selectPage(p, new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, userId)
                .orderByDesc(Notification::getCreatedAt)
                .orderByDesc(Notification::getId));
        List<Notification> rows = result.getRecords();
        if (rows.isEmpty()) {
            return PageUtils.result(result, List.of());
        }
        Set<Long> actorIds = rows.stream()
                .map(Notification::getActorId)
                .filter(Objects::nonNull)
                .collect(Collectors.toSet());
        UserCardAssembler assembler = userCardAssemblerProvider.getIfAvailable();
        Map<Long, UserCard> actorMap = (assembler != null && !actorIds.isEmpty())
                ? assembler.assembleCardMap(actorIds)
                : Map.of();
        List<NotificationDto> dtos = rows.stream()
                .map(n -> toDto(n, n.getActorId() == null ? null : actorMap.get(n.getActorId())))
                .toList();
        return PageUtils.result(result, dtos);
    }

    public long unreadCount(Long userId) {
        Long cnt = notificationMapper.selectCount(new LambdaQueryWrapper<Notification>()
                .eq(Notification::getUserId, userId)
                .eq(Notification::getIsRead, false));
        return cnt == null ? 0L : cnt;
    }

    @Transactional
    public void markRead(Long userId, Long notificationId) {
        Notification notification = notificationMapper.selectById(notificationId);
        if (notification == null || !userId.equals(notification.getUserId())) {
            throw new BusinessException(ErrorCode.NOTIFICATION_NOT_FOUND);
        }
        if (!Boolean.TRUE.equals(notification.getIsRead())) {
            notificationMapper.update(null, new LambdaUpdateWrapper<Notification>()
                    .eq(Notification::getId, notificationId)
                    .eq(Notification::getUserId, userId)
                    .set(Notification::getIsRead, true));
        }
    }

    @Transactional
    public void markAllRead(Long userId) {
        notificationMapper.update(null, new LambdaUpdateWrapper<Notification>()
                .eq(Notification::getUserId, userId)
                .eq(Notification::getIsRead, false)
                .set(Notification::getIsRead, true));
    }

    protected static NotificationDto toDto(Notification n, UserCard actor) {
        return new NotificationDto(
                n.getId(),
                n.getType(),
                actor,
                n.getTargetType(),
                n.getTargetId(),
                n.getContent(),
                Boolean.TRUE.equals(n.getIsRead()),
                n.getCreatedAt()
        );
    }
}
