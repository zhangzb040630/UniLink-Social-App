# UniLink Backend

Spring Boot 3 + MyBatis-Plus + MySQL 8 + Redis 7 模块化单体后端。

## 前置

- JDK 17+、Maven 3.9+
- 本机 MySQL 8 服务（3306，库 `unilink` / `unilink_test`，账号 `unilink` / `unilink123`）
- 本地 Redis（`C:\Redis-x64-3.2.100`，6379；未启动时在安装目录运行 `redis-server.exe redis.windows.conf`）
- Docker 非必需；根目录 `docker-compose.yml` 仅作为可选标准化环境/部署预留

## 启动

```bash
# 确认本地 MySQL 与 Redis 在运行后，启动后端（Flyway 自动建表 + 种子标签；首次启动创建管理员账号）
cd backend && ./mvnw.cmd spring-boot:run
```

- 服务地址：http://localhost:8080
- Swagger UI：http://localhost:8080/swagger-ui.html
- 管理员种子账号：`admin` / `Admin@123456`（`unilink.admin.*` 配置，上线前务必修改）
- 上传文件目录：`backend/uploads/`（可通过 `unilink.upload.dir` 修改）

## 测试

```bash
cd backend && ./mvnw.cmd test
```

集成测试连接本机 MySQL 测试库 `unilink_test` 与本地 Redis：测试上下文启动时 Flyway clean + migrate 重置表结构，每条测试前 flushDb 清空 Redis，无需 Docker。

## Phase 1 已实现接口

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/auth/register` | 注册（用户名/密码/手机号必填，邮箱选填） |
| POST | `/api/auth/login` | 登录（失败 5 次锁 10 分钟） |
| POST | `/api/auth/logout` | 登出（当前会话失效） |
| GET | `/api/auth/me` | 当前登录用户 |
| GET | `/api/users/me` | 我的资料（含标签） |
| PUT | `/api/users/me/profile` | 更新资料 |
| PUT | `/api/users/me/onboarding` | 完成新手引导（3~5 标签 + 当前状态） |
| PUT | `/api/users/me/tags` | 修改标签（3~15 个） |
| PUT | `/api/users/me/password` | 修改密码 |
| PUT | `/api/users/me/email` | 补填/修改邮箱 |
| POST | `/api/users/me/avatar` | 上传头像（multipart `file`） |
| GET | `/api/tags?keyword=` | 标签库（预设 + 自定义） |
| POST | `/api/tags/custom` | 新建自定义标签（2-10 字） |
| POST | `/api/files/upload?scene=` | 图片上传（≤10MB jpg/png/webp/gif） |

## Phase 2 已实现接口

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/plaza/profiles` | 资料卡广场（标签/性别/年龄/城市/学校职业筛选与分页） |
| GET | `/api/plaza/posts` | 广场动态流（按可见性与拉黑过滤，首页 Redis 30s 缓存） |
| GET | `/api/users/{id}` | 用户主页（全量标签、关系态、可见动态分页） |
| GET | `/api/users/online?ids=` | 批量查询在线状态（最多 100 人） |
| POST | `/api/posts` | 发布动态（图文/纯图、四档可见性、过期时间、50/天限流） |
| GET | `/api/posts/{id}` | 动态详情（不可见返回 404 `30001`） |
| DELETE | `/api/posts/{id}` | 作者逻辑删除动态 |
| POST / DELETE | `/api/posts/{id}/like` | 幂等点赞/取消点赞（首次触发 `POST_LIKE` 通知） |
| POST / DELETE | `/api/posts/{id}/favorite` | 幂等收藏/取消收藏（首次触发 `POST_FAVORITE` 通知） |
| GET | `/api/posts/{id}/comments` | 一级评论分页（含 `replyCount` 与前 3 条 `topReplies`） |
| GET | `/api/posts/{id}/comments/{rootId}/replies` | 二级回复分页 |
| POST | `/api/posts/{id}/comments` | 发布一级评论/二级回复（100/天限流，触发通知） |
| DELETE | `/api/posts/{id}/comments/{commentId}` | 删除评论（一级级联软删，精确扣减计数） |
| GET | `/api/me/posts` | 我的动态（含私密与过期标记） |
| GET | `/api/me/liked/posts` | 我点赞的动态（自动过滤失效/不可见） |
| GET | `/api/me/favorites/posts` | 我收藏的动态（自动过滤失效/不可见） |

## Phase 3 已实现接口

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/friends/requests` | 发送好友申请（30/天限流，500 上限） |
| GET | `/api/friends/requests?type=received\|sent` | 收到的/发出的好友申请分页 |
| POST | `/api/friends/requests/{id}/accept` | 同意好友申请（建好友+私聊会话+通知） |
| POST | `/api/friends/requests/{id}/reject` | 拒绝好友申请（通知） |
| POST | `/api/friends/requests/{id}/cancel` | 撤回好友申请 |
| GET | `/api/friends` | 好友列表（含在线状态） |
| DELETE | `/api/friends/{userId}` | 静默删除好友 |
| POST / DELETE | `/api/blocks/{userId}` | 拉黑（解除好友+取消待处理申请）/ 解除拉黑 |
| GET | `/api/blocks` | 黑名单列表 |
| POST | `/api/teams` | 创建队伍（自动成为队长+建群聊会话） |
| PUT | `/api/teams/{id}` | 队长编辑队伍 |
| GET | `/api/teams` | 队伍列表（公开+可见私密，隐藏过期超 3 天） |
| GET | `/api/teams/search?keyword=` | 按标题搜索队伍 |
| GET | `/api/teams/mine?role=created\|joined` | 我的队伍（保留过期队伍） |
| GET | `/api/teams/{id}` | 队伍详情（含成员/角色/会话 ID） |
| PUT | `/api/teams/{id}/announcement` | 队长发/改公告 |
| POST | `/api/teams/{id}/join` | 自由/密码加入队伍（Redis 分布式锁防超员） |
| POST | `/api/teams/{id}/join-requests` | 答题审核提交入队申请 |
| DELETE | `/api/teams/{id}/join-requests/{reqId}` | 申请人撤回入队申请 |
| GET | `/api/teams/{id}/join-requests?status=PENDING\|HANDLED` | 队长查看入队申请列表 |
| POST | `/api/teams/{id}/join-requests/{reqId}/approve` | 队长审批通过（Redis 分布式锁防超员） |
| POST | `/api/teams/{id}/join-requests/{reqId}/reject` | 队长审批拒绝 |
| DELETE | `/api/teams/{id}/members/{userId}` | 队长移除成员 |
| DELETE | `/api/teams/{id}/members/me` | 队员主动退出（队长不可） |
| POST | `/api/teams/{id}/dissolve` | 队长解散队伍（群聊保留只读，通知全员） |
| POST / DELETE | `/api/teams/{id}/like` | 幂等点赞/取消点赞队伍 |
| POST / DELETE | `/api/teams/{id}/favorite` | 幂等收藏/取消收藏队伍 |
| GET | `/api/me/liked/teams` | 我点赞的队伍（自动过滤解散/不可见/过期超 3 天） |
| GET | `/api/me/favorites/teams` | 我收藏的队伍（自动过滤解散/不可见/过期超 3 天） |

## Phase 4 已实现接口与 WebSocket 协议

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/chat/conversations` | 会话列表（含未读数/陌生人剩余额度/解散标记） |
| POST | `/api/chat/private/{userId}` | 打开或创建私聊会话 |
| GET | `/api/chat/conversations/{id}/messages?beforeId=&limit=` | 历史消息分页（过滤入队前消息） |
| POST | `/api/chat/conversations/{id}/messages` | 发送消息（REST，与 WS 共用幂等与额度逻辑） |
| POST | `/api/chat/conversations/{id}/read` | 上报已读（单调递增） |
| WS | `/ws?token=<JWT>` | 原生 JSON 协议：`PING/PONG`、`CHAT_SEND/CHAT_ACK/CHAT_MSG`、`READ`、`NOTIFY`、`ERROR` |
| GET | `/api/notifications` | 通知分页列表 |
| GET | `/api/notifications/unread-count` | 通知未读数 |
| POST | `/api/notifications/{id}/read` | 单条通知已读 |
| POST | `/api/notifications/read-all` | 全部通知已读 |
| GET | `/api/recommendations?refresh=false` | 相似用户推荐（Jaccard+属性加权+理由+Redis 300s 缓存） |
| GET | `/api/search/users?keyword=` | 搜索用户（用户名/昵称/标签名） |
| GET | `/api/search/teams?keyword=` | 搜索队伍（复用私密与过期规则） |
| GET | `/api/search/tags?keyword=` | 搜索标签（含使用人数） |
| GET | `/api/tags/{id}/users` | 某标签下的用户列表 |

统一响应：`{code, message, data}`；错误码见 `ErrorCode` 枚举。
