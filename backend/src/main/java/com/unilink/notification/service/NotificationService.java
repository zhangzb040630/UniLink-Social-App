package com.unilink.notification.service;

import com.unilink.notification.NotificationType;
import com.unilink.notification.TargetType;
import com.unilink.notification.entity.Notification;
import com.unilink.notification.mapper.NotificationMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.ZoneOffset;

@Service
public class NotificationService {

    private static final int MAX_CONTENT_LENGTH = 255;

    private final NotificationMapper notificationMapper;

    public NotificationService(NotificationMapper notificationMapper) {
        this.notificationMapper = notificationMapper;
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
    }
}
