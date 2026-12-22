package com.unilink.notification.service;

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

import java.time.LocalDateTime;
import java.time.ZoneOffset;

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
