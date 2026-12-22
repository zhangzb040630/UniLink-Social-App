# Phase 4 — 聊天/WS/通知 + 推荐/搜索（M6 + M7）执行级实施计划

> **依据**：`docs/superpowers/specs/2026-12-18-unilink-design.md`（§4.6、§6.6–6.9）、`docs/superpowers/plans/2026-12-18-unilink-master-plan.md`（§2、§5）。

**Goal:** 完成聊天消息 REST 与陌生人额度、原生 WebSocket `/ws` 实时通道与通知推送、通知 REST 接口、相似用户推荐（打分/理由/Redis 缓存与失效）、用户/队伍/标签搜索与标签下用户列表，通过全部单元与集成测试。

**环境约定：** 本机 MySQL 8 服务（`unilink` / `unilink_test`）与本地 Redis 3.2.100（测试使用 db 1，仅用基础命令）；所有时间统一 UTC；MyBatis XML 统一放在 `backend/src/main/resources/com/unilink/<module>/mapper/` 下。

---

## 任务清单

### Task 4.1 — 错误码扩展 + 聊天消息 REST + 陌生人额度 + 未读已读
- [ ] 修改 `common/error/ErrorCode.java`：追加 `CONVERSATION_NOT_FOUND(40407)`、`NOTIFICATION_NOT_FOUND(40408)`、`TAG_NOT_FOUND(40409)`、`NOT_FRIEND_LIMIT(50001)`、`MSG_TOO_LONG(50002)`、`STRANGER_NO_IMAGE(50003)`、`NOT_CONVERSATION_MEMBER(50004)`、`TEAM_CHAT_READONLY(50005)`。
- [ ] 新建 `team/dto/TeamSummary.java`，扩展 `TeamQueryService.getSummary` / `getSummaryMap`。
- [ ] 扩展 `ConversationMapper`（+ XML）、`ConversationMemberMapper`、`MessageMapper`（+ XML）。
- [ ] 新建 `chat/dto/{MessageDto,SendMessageRequest,MarkReadRequest,ConversationItem}.java`、`chat/service/MessageService.java`、`chat/controller/ChatController.java`（5 个接口）。
- [ ] 集成测试：`ChatFlowIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=ChatFlowIT`；提交 `feat(chat): 实现聊天消息 REST、陌生人额度控制与未读已读`。

### Task 4.2 — 原生 WebSocket `/ws` 实时通道与通知推送
- [ ] 新建 `notification/dto/NotificationDto.java`。
- [ ] 新建 `ws/{WsSessionRegistry,WsPusher,AuthHandshakeInterceptor,UniWebSocketHandler,WebSocketConfig}.java`。
- [ ] 改造 `NotificationService.create(...)`：注入 `ObjectProvider<WsPusher>` 与 `ObjectProvider<UserCardAssembler>` 推送 `NOTIFY`。
- [ ] 集成测试：`WebSocketIT`（`RANDOM_PORT` + `StandardWebSocketClient`）。
- [ ] 验证：`.\mvnw.cmd test -Dtest=WebSocketIT`；提交 `feat(ws): 实现原生 WebSocket 实时聊天与通知推送通道`。

### Task 4.3 — 通知 REST 接口
- [ ] 扩展 `NotificationService`（`list`、`unreadCount`、`markRead`、`markAllRead`）。
- [ ] 新建 `notification/controller/NotificationController.java`（4 个接口）。
- [ ] 集成测试：`NotificationIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=NotificationIT`；提交 `feat(notification): 实现通知分页列表、未读数与单条全部已读接口`。

### Task 4.4 — 相似用户推荐与缓存
- [ ] 新建 `recommend/service/RecommendCache.java`（Redis 键 `rec:{viewerId}` TTL 300s）。
- [ ] 在 `UserService`、`FriendService`、`BlockService` 接入缓存失效。
- [ ] 扩展 `UserQueryMapper`（+ XML）与 `UserQueryService`（候选查询与 `UserFeatureSnapshot` 批量组装）。
- [ ] 新建 `recommend/dto/{RecommendItem,RecommendResponse}.java`、`recommend/service/{RecommendScorer,RecommendService}.java`、`recommend/controller/RecommendController.java`。
- [ ] 单测 `RecommendScorerTest` + 集成测试 `RecommendIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest="RecommendScorerTest,RecommendIT"`；提交 `feat(recommend): 实现标签相似度推荐打分、理由生成与缓存失效`。

### Task 4.5 — 搜索（用户/队伍/标签）+ 标签用户列表
- [ ] 扩展 `UserQueryMapper`（+ XML）与 `UserQueryService`（`searchUsers`、`searchTags`、`listUsersByTag`）。
- [ ] 新建 `user/dto/{SearchUserItem,SearchTagItem}.java`、`user/controller/SearchController.java`。
- [ ] 扩展 `TagController`：新增 `GET /api/tags/{id}/users`。
- [ ] 集成测试：`SearchIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=SearchIT`；提交 `feat(search): 实现用户队伍标签搜索与标签下用户列表接口`。

---

## Phase 4 验收清单
- [ ] Task 4.1–4.5 全部完成并逐任务提交
- [ ] `.\mvnw.cmd test` 全量通过（Phase 1–4）
- [ ] 更新 Master Plan §5 勾选状态与 `backend/README.md` 接口清单
