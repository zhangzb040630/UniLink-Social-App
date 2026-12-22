package com.unilink.ws;

import com.unilink.chat.dto.MessageDto;
import com.unilink.notification.dto.NotificationDto;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;

@Component
public class WsPusher {

    private final WsSessionRegistry registry;

    public WsPusher(WsSessionRegistry registry) {
        this.registry = registry;
    }

    public void pushChatMessage(List<Long> memberIds, MessageDto message) {
        if (memberIds == null || memberIds.isEmpty() || message == null) {
            return;
        }
        Map<String, Object> frame = Map.of(
                "type", "CHAT_MSG",
                "message", message
        );
        for (Long memberId : memberIds) {
            registry.sendToUser(memberId, frame);
        }
    }

    public void pushNotification(Long userId, NotificationDto notification) {
        if (userId == null || notification == null) {
            return;
        }
        Map<String, Object> frame = Map.of(
                "type", "NOTIFY",
                "notification", notification
        );
        registry.sendToUser(userId, frame);
    }
}
