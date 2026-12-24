# UniLink 总实施计划（Master Plan）

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 按已批准的设计文档实现 UniLink 陌生人交友 App 的完整后端（Spring Boot 模块化单体）与 Flutter App / Flutter Web 管理后台的接口接入，本地跑通全部功能。

**Architecture:** 模块化单体 Spring Boot 3 + MyBatis-Plus + MySQL 8 + Redis 7 + 原生 WebSocket `/ws`，本地 `uploads/` 存储；Flutter App（`unilink-app-code/`，36 屏 UI 已完成）与 Flutter Web 管理后台（`unilink-admin-code/`，7 屏 UI 已完成）通过 REST + WS 接入后端。

**Tech Stack:** Java 17、Spring Boot 3.3.x、Spring Security + JWT（jjwt 0.12.x）+ Redis 会话、MyBatis-Plus、Flyway、MySQL 8、Redis 7、springdoc-openapi、JUnit 5 + Testcontainers；Flutter 3.x、Riverpod、dio、web_socket_channel、flutter_secure_storage、image_picker。

**依据文档：**
- 设计文档：`docs/superpowers/specs/2026-12-18-unilink-design.md`（下称 **spec**）
- 信息架构：`docs/design/information-architecture.md`
- 图表：`docs/diagrams/*.drawio`

---

## 0. 前置条件与环境

| 项 | 要求 | 检查命令 |
|---|---|---|
| JDK | 17+ | `java -version` |
| Maven | 3.9+（或使用生成的 Maven Wrapper `mvnw.cmd`） | `mvn -v` |
| MySQL / Redis | 本机 MySQL 8 服务（3306；`unilink` / `unilink_test` 库，账号 `unilink` / `unilink123`，root 密码 `123456`）与本地 Redis（`C:\Redis-x64-3.2.100`，6379） | `mysql -uroot -p123456 -e "SELECT 1"`、`/c/Redis-x64-3.2.100/redis-cli.exe ping` |
| Flutter SDK | `C:\Flutter\bin\flutter.bat`（不在 PATH，需绝对路径调用） | `C:\Flutter\bin\flutter.bat --version` |
| Node.js | 22+（仅用于脚本时） | `node --version` |

约定：Windows 环境使用 Git Bash 语法执行命令；Maven Wrapper 在 Windows 下用 `./mvnw.cmd`（Git Bash）或 `.\mvnw.cmd`（PowerShell）。本机未安装 Docker，**Docker 非必需**：本地运行与集成测试直接使用本机 MySQL 8 服务（库 `unilink` / `unilink_test`）与本地 Redis 3.2.100（仅使用基础命令）；`docker-compose.yml` 仅作为后续部署/标准环境的可选文件保留。

---

## 1. 阶段划分总览

| 阶段 | 里程碑（spec §12） | 范围 | 详细计划文件 | 产出（可独立运行/验收） |
|---|---|---|---|---|
| **Phase 1** | M1 + M2 | 工程框架、Flyway 全量 23 表、common/config/security、Redis 会话、auth、user（资料/标签/引导/密码/邮箱）、file 上传、敏感词、限流、Swagger | `2026-12-18-unilink-phase1-backend-foundation-auth.md`（**执行级，含完整代码**） | 后端可启动；注册/登录/引导/资料/标签/上传接口可用并有集成测试 |
| **Phase 2** | M3 | 资料卡广场、用户主页、动态（发布/可见性/详情/流/点赞/收藏/二级评论）、我的动态/点赞/收藏、通知基础写入 | 本文 §3 | 动态全流程可用；可见性矩阵测试通过 |
| **Phase 3** | M4 + M5 | 好友申请/好友/拉黑、聊天会话基础（conversations/members）、队伍全流程（创建/加入三方式/审批/成员/公告/解散/点赞收藏/过期规则/我的队伍） | 本文 §4 | 好友与队伍全流程可用；并发容量测试通过 |
| **Phase 4** | M6 + M7 | 聊天消息 REST、陌生人额度、WebSocket 实时通道、通知 REST、推荐打分与缓存、搜索（用户/队伍/标签）、标签用户列表 | 本文 §5 | WS 收发 + 通知推送 + 推荐/搜索可用 |
| **Phase 5** | M8 | 举报、管理后台 API（概览/举报处理/用户封禁解封/动态下架/队伍解散/标签清理）、封禁联动 | 本文 §6 | 管理后台全部接口可用且有集成测试 |
| **Phase 6** | M9 + M10 | Flutter App 接入（core 网络/存储/WS + Riverpod + 逐模块 repository 替换 mock）、管理后台 Flutter Web 接入、双账号端到端冒烟 | 本文 §7 | App 与后台真实连后端跑通主流程 |

说明：Phase 2–5 的顺序允许 Phase 2 与 Phase 3 互换（无相互依赖），Phase 4 依赖 Phase 3（会话/队伍/好友），Phase 5 依赖 Phase 2–4，Phase 6 依赖 Phase 1–5。**开始每个阶段前，依据本文对应章节把该阶段的任务展开为执行级 TDD 计划（同 Phase 1 的格式）再动手。**

---

## 2. 通用开发约定（所有阶段遵守）

### 2.1 目录与包结构（backend/）

```
backend/
├── pom.xml
├── mvnw / mvnw.cmd / .mvn/
└── src/
    ├── main/java/com/unilink/
    │   ├── UniLinkApplication.java
    │   ├── common/        # api(ApiResponse, PageResult)、error(ErrorCode, BusinessException, GlobalExceptionHandler)、ratelimit、sensitive、util
    │   ├── config/        # MybatisPlusConfig、WebConfig、OpenApiConfig、JacksonConfig、AdminInitializer
    │   ├── security/      # JwtService、SessionService、JwtAuthFilter、OnboardingGateFilter、SecurityConfig、AuthUser、RestAuthHandlers
    │   ├── auth/          # controller / service / dto / entity / mapper
    │   ├── user/
    │   ├── friend/
    │   ├── post/
    │   ├── team/
    │   ├── chat/
    │   ├── notification/
    │   ├── recommend/
    │   ├── moderation/
    │   ├── admin/
    │   ├── file/
    │   └── ws/
    ├── main/resources/
    │   ├── application.yml
    │   ├── application-test.yml
    │   ├── sensitive-words.txt
    │   └── db/migration/  # V1__init_schema.sql, V2__seed_tags.sql …
    └── test/java/com/unilink/…
```

每个业务模块内部固定分包：`controller/`、`service/`、`dto/`、`entity/`、`mapper/`（需要复杂 SQL 时在同包放 `XxxMapper.xml` 并在 `application.yml` 配 `mybatis-plus.mapper-locations=classpath*:com/unilink/**/mapper/*.xml`）。跨模块只能调用对方的 `service` 接口。

### 2.2 统一响应与错误码

- 成功：HTTP 200 `{ "code": 0, "message": "ok", "data": … }`
- 失败：HTTP 状态与 `code` 对应，`data` 为 null，`message` 为可直接展示的中文提示
- 分页请求参数：`page`（默认 1）、`pageSize`（默认 20，最大 50）；分页响应：`{ "list": [...], "total": n, "page": p, "pageSize": s }`
- 时间：DB 与 Java 均用 `LocalDateTime`（UTC）；Jackson 输出 ISO-8601（`spring.jackson.serialization.write-dates-as-timestamps=false`）

**错误码分段（`ErrorCode` 枚举，HTTP 状态写在枚举里）：**

| 段 | 含义 | 示例 |
|---|---|---|
| 0 | 成功 | OK |
| 40000–40099 | 通用参数/业务错误 | BAD_REQUEST(40000)、VALIDATION_FAILED(40001)、SENSITIVE_WORD(40002)、METHOD_NOT_ALLOWED(40500) |
| 40100 | 未登录/会话失效 | UNAUTHORIZED |
| 40300–40399 | 无权限/门禁 | FORBIDDEN、ONBOARDING_REQUIRED(40301) |
| 40400–40499 | 不存在/不可见 | NOT_FOUND、USER_NOT_FOUND、POST_NOT_FOUND、TEAM_NOT_FOUND |
| 40900–40999 | 冲突/状态不允许 | CONFLICT、ALREADY_EXISTS |
| 42900 | 限流 | RATE_LIMITED |
| 50000 | 服务器内部 | INTERNAL_ERROR |
| 100xx | auth/user | USERNAME_TAKEN(10001)、PHONE_TAKEN(10002)、EMAIL_TAKEN(10003)、BAD_CREDENTIALS(10004)、ACCOUNT_LOCKED(10005)、ACCOUNT_BANNED(10006) |
| 200xx | friend/block | ALREADY_FRIEND(20001)、REQUEST_PENDING(20002)、REVERSE_PENDING(20003)、BLOCKED(20004)、FRIEND_LIMIT(20005) |
| 300xx | post | POST_INVISIBLE(30001)、NOT_POST_AUTHOR(30002)、DAILY_LIMIT(30003) |
| 410xx | team | TEAM_FULL(41001)、TEAM_ENDED(41002)、TEAM_DISSOLVED(41003)、ALREADY_MEMBER(41004)、JOIN_PENDING(41005)、WRONG_PASSWORD(41006)、LEADER_CANNOT_LEAVE(41007)、NOT_LEADER(41008)、NOT_MEMBER(41009)、MAX_MEMBERS_TOO_SMALL(41010)、PRIVATE_FORBIDDEN(41011) |
| 500xx | chat | NOT_FRIEND_LIMIT(50001)、MSG_TOO_LONG(50002)、STRANGER_NO_IMAGE(50003)、NOT_CONVERSATION_MEMBER(50004)、TEAM_CHAT_READONLY(50005) |
| 600xx | moderation/admin | ALREADY_REPORTED(60001)、REPORT_NOT_PENDING(60002)、CANNOT_BAN_ADMIN(60003) |

### 2.3 权限与门禁

- `JwtAuthFilter` 解析 `Authorization: Bearer <token>` → 校验 Redis 会话 → 写入 `SecurityContext`，principal 为 `AuthUser(userId, role, sid)`（`@AuthenticationPrincipal AuthUser me` 取用）。
- 白名单：`/api/auth/register`、`/api/auth/login`、`/uploads/**`、`/swagger-ui/**`、`/v3/api-docs/**`、`/ws/**`（握手单独鉴权）。其余需登录；`/api/admin/**` 需 `ROLE_ADMIN`。
- `OnboardingGateFilter`：已登录但 `users.onboarding_done=0` 的用户，只允许访问前缀 `/api/auth/**`、`/api/files/**`、`/uploads/**` 以及**精确路径** `/api/tags`、`/api/tags/custom`、`/api/users/me`、`/api/users/me/profile`、`/api/users/me/onboarding`、`/api/users/me/tags`、`/api/users/me/email`、`/api/users/me/password`、`/api/users/me/avatar`（不得放行 `/api/tags` 前缀，防止越权访问 `/api/tags/{id}/users`），其他返回 403 `ONBOARDING_REQUIRED`。
- 越权/不可见资源统一返回 404 语义（`*_NOT_FOUND`/`*_INVISIBLE`），不泄露存在性；只有明确权限错误才用 403。
- 被封禁（BANNED）用户的会话在封禁时被 `SessionService.revokeAll(userId)` 清除。

### 2.4 通知类型（14 类，`notifications.type`）

| type | 触发 | 接收者 | 点击跳转 | content 示例 |
|---|---|---|---|---|
| FRIEND_REQUEST | 收到好友申请 | 被申请方 | 好友申请页 | `{actor} 请求加你为好友` |
| FRIEND_ACCEPTED | 好友申请通过 | 申请方 | 用户主页(actor) | `{actor} 同意了你的好友申请` |
| FRIEND_REJECTED | 好友申请被拒 | 申请方 | 好友申请页 | `{actor} 婉拒了你的好友申请` |
| TEAM_APPLY | 提交入队申请（答题审核） | 队长 | 队长审批页 | `{actor} 申请加入你的队伍「{team}」` |
| TEAM_APPROVED | 入队申请通过 | 申请人 | 队伍详情 | `你已加入队伍「{team}」` |
| TEAM_REJECTED | 入队申请被拒 | 申请人 | 队伍详情 | `加入队伍「{team}」的申请未通过` |
| TEAM_REMOVED | 被队长移除 | 被移除队员 | 队伍详情 | `你已被移出队伍「{team}」` |
| TEAM_DISSOLVED | 队伍解散 | 全体队员 | 队伍详情 | `队伍「{team}」已解散` |
| POST_LIKE | 动态被点赞 | 动态作者 | 动态详情 | `{actor} 赞了你的动态` |
| POST_COMMENT | 动态被一级评论 | 动态作者 | 动态详情 | `{actor} 评论了你的动态` |
| POST_REPLY | 评论被回复 | 被回复者 | 动态详情 | `{actor} 回复了你的评论` |
| POST_FAVORITE | 动态被收藏 | 动态作者 | 动态详情 | `{actor} 收藏了你的动态` |
| TEAM_LIKE | 队伍被点赞 | 队长 | 队伍详情 | `{actor} 赞了你的队伍「{team}」` |
| TEAM_FAVORITE | 队伍被收藏 | 队长 | 队伍详情 | `{actor} 收藏了你的队伍「{team}」` |

规则：自己触发的不通知自己；`actor_id` 为触发者；`target_type/target_id` 用于跳转（POST/COMMENT→post id，TEAM→team id，USER→user id，FRIEND_REQUEST→申请记录 id）。Phase 2 只做 `notifications` 写入（`NotificationService.create`）；Phase 4 加 WS `NOTIFY` 推送与 REST 列表/未读/已读。

### 2.5 限流键（RateLimiter，Redis 固定窗口计数）

| 场景 | key | 阈值 |
|---|---|---|
| 登录失败 | `login:fail:{username}` | 5 次 / 10 分钟锁 |
| 好友申请 | `limit:friend-req:{userId}:{yyyyMMdd}` | 30 / 天 |
| 发动态 | `limit:post:{userId}:{yyyyMMdd}` | 50 / 天 |
| 发评论 | `limit:comment:{userId}:{yyyyMMdd}` | 100 / 天 |
| WS 消息 | `limit:ws-msg:{userId}` | 30 / 10 秒 |
| 上传 | 单文件大小由 multipart 配置限制 | ≤10MB |

### 2.6 提交规范

- **提交注释必须使用中文**，采用 Conventional Commits 前缀格式：`<type>(<scope>): <中文描述>`（如 `feat(backend-auth): 实现注册与登录接口`），一个任务至少一次提交。
- 只 `git add` 明确列出的文件，不提交 `target/`、`uploads/`、`.idea/`、`.dart_tool/`、`build/`。
- 每个 Phase 结束更新 `docs/superpowers/plans/` 中对应勾选状态（如使用）。

### 2.7 图片上传约定

- `POST /api/files/upload`（multipart 字段名 `file`，可选 query `scene=avatar|post|team-cover|chat`），仅登录用户。
- 校验：Content-Type ∈ {image/jpeg,image/png,image/webp,image/gif} 且扩展名一致白名单；≤10MB；UUID 文件名；返回 `{ "url": "/uploads/{scene}/{uuid}.{ext}" }`。
- 客户端把返回的 URL 作为业务字段提交（动态 `imageUrls[]`、队伍 `coverUrl`、头像直接更新 `avatar_url`、聊天图片消息 `content` 为 URL）。

---

## 3. Phase 2 — 广场与动态（M3）

**目标**：资料卡广场、用户主页、动态全流程（发布/可见性/详情/流/点赞/收藏/二级评论/我的动态/我的点赞/我的收藏），并落地通知表写入。

**新增依赖/基础**：无新表（V1 已建全部 23 表）；新增 `notification` 模块实体 `Notification`、`NotificationMapper`、`NotificationType/TargetType` 枚举、`NotificationService.create(userId, type, actorId, targetType, targetId, content)`（只写库，Phase 4 加推送）。

### Task 2.1 动态模块基础（实体/Mapper/可见性判定）

**Files:**
- Create: `backend/src/main/java/com/unilink/post/entity/{Post,PostImage,PostVisibleUser,PostLike,PostFavorite,PostComment}.java`
- Create: `backend/src/main/java/com/unilink/post/mapper/{PostMapper,PostImageMapper,PostVisibleUserMapper,PostLikeMapper,PostFavoriteMapper,PostCommentMapper}.java`
- Create: `backend/src/main/java/com/unilink/post/service/PostAccessService.java`
- Create: `backend/src/main/java/com/unilink/notification/{entity/Notification.java,mapper/NotificationMapper.java,service/NotificationService.java,NotificationType.java,TargetType.java}`
- Create: `backend/src/main/java/com/unilink/friend/service/FriendshipQuery.java` —— 复用接口（Phase 3 实现类 `FriendshipQueryImpl`；为避免 Phase 2 依赖 Phase 3，先在本任务直接查询 `friendships` 表写一个最小 `PostAccessService.areFriends(a,b)` SQL；Phase 3 建立 friend 模块后再统一替换为 `FriendshipService.areFriends`）。**决定：Phase 2 内 `PostAccessService` 直接注入 `PostMapper.areFriends/countBlocks` 的原生 SQL 方法。**
- Test: `backend/src/test/java/com/unilink/post/service/PostAccessServiceTest.java`（纯单元矩阵测试，见下）

**规则（`PostAccessService`）：**
- `canView(Post post, Long viewerId, boolean viewerIsFriend, boolean inPartialList, boolean blocked)` 纯函数矩阵：
  - `deleted=1` → false（作者也不可见，返回不存在）
  - viewer == author → true（含 PRIVATE、过期）
  - blocked（双向任一）→ false
  - 过期（`expiresAt != null && expiresAt.isBefore(now)`）→ false
  - PUBLIC → true
  - FRIENDS → viewerIsFriend
  - PARTIAL → inPartialList && viewerIsFriend
  - PRIVATE → false
- `public FeedScope`: 流内条目 = 对 viewer 可见的未过期帖子，且自己的帖子排除 PRIVATE（自己的私密只在「我的动态」）。

**测试矩阵（单元测试逐条断言）：** 公开未过期/过期；好友可见（好友/陌生人）；指定好友（名单内好友/名单内已非好友/名单外好友）；私密（作者/他人）；被拉黑双向；已删除。至少 12 个断言。

**验收**：`./mvnw.cmd test -Dtest=PostAccessServiceTest` 通过；提交 `feat(post): add post entities and visibility rules`。

### Task 2.2 发布 / 删除 / 我的动态 / 我的点赞 / 我的收藏

**Files:**
- Create: `post/dto/{CreatePostRequest,PostCard,PostDetail,PageQuery}.java`、`post/service/PostService.java`、`post/controller/PostController.java`、`post/controller/MePostController.java`

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/posts` | 发布。body `{content, imageUrls[], visibility, visibleUserIds[], expiresAt?}` |
| DELETE | `/api/posts/{id}` | 作者逻辑删除 |
| GET | `/api/me/posts?page=` | 我的动态（含私密/过期，带 `visibility`、`expired` 标记，倒序） |
| GET | `/api/me/liked/posts?page=` | 我点赞的动态（按点赞时间倒序，过滤已不可见/已删除；含 `likedAt`） |
| GET | `/api/me/favorites/posts?page=` | 我收藏的动态（同上） |

**发布校验（顺序）：** 频率 `limit:post:{uid}:{yyyyMMdd}` 50/天 → 敏感词（content）→ `content` 去空白后 ≤2000 且（content 非空 或 imageUrls 非空）→ `imageUrls.size() ≤ 9` 且每个以 `/uploads/` 开头 → `visibility ∈ {PUBLIC,FRIENDS,PARTIAL,PRIVATE}` → PARTIAL 时 `visibleUserIds` 与作者好友取交集后非空，仅保存交集 → `expiresAt == null || expiresAt > now`。事务：insert posts + post_images + post_visible_users。`content` 可为空字符串（纯图）。

**验收**：集成测试 `PostFlowIT`（发布→我的动态可见含私密；无内容/超 9 图/超长/PARTIAL 无好友均 400；非作者删除 404）。提交 `feat(post): publish, delete and my posts/likes/favorites`。

### Task 2.3 动态详情 + 广场动态流

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/posts/{id}` | 详情：`PostDetail{id, author(UserCard), content, images[], visibility, expiresAt, createdAt, likeCount, favoriteCount, commentCount, liked, favorited, isAuthor, expired}`；不可见/已删/作者封禁/拉黑 → 404 `POST_INVISIBLE` |
| GET | `/api/plaza/posts?page=` | 广场动态流（SQL 见下） |

**流查询 SQL（`PostMapper.xml` `selectFeed`）：**

```sql
SELECT p.* FROM posts p
JOIN users u ON u.id = p.author_id AND u.status = 'ACTIVE'
WHERE p.deleted = 0
  AND (p.expires_at IS NULL OR p.expires_at > UTC_TIMESTAMP())
  AND (p.author_id = #{viewerId} OR NOT EXISTS (
      SELECT 1 FROM blocks b
      WHERE (b.blocker_id = #{viewerId} AND b.blocked_id = p.author_id)
         OR (b.blocker_id = p.author_id AND b.blocked_id = #{viewerId})))
  AND (
    p.visibility = 'PUBLIC'
    OR (p.author_id = #{viewerId} AND p.visibility <> 'PRIVATE')
    OR (p.visibility = 'FRIENDS' AND EXISTS (
        SELECT 1 FROM friendships f
        WHERE f.user_a_id = LEAST(p.author_id, #{viewerId}) AND f.user_b_id = GREATEST(p.author_id, #{viewerId})))
    OR (p.visibility = 'PARTIAL' AND EXISTS (
        SELECT 1 FROM post_visible_users v WHERE v.post_id = p.id AND v.user_id = #{viewerId})
        AND EXISTS (SELECT 1 FROM friendships f
        WHERE f.user_a_id = LEAST(p.author_id, #{viewerId}) AND f.user_b_id = GREATEST(p.author_id, #{viewerId})))
  )
ORDER BY p.created_at DESC, p.id DESC
```

**缓存（可选增强，同一任务做）**：无筛选首页（`page=1`）结果写入 Redis `feed:posts:p1:{viewerId}` TTL 30s；发布/删除/拉黑/加好友时失效相关用户键（实现 `FeedCacheEvictor.evict(viewerId)`；可先只按 viewer 失效）。`UserCard` 由 `user/service/UserCardAssembler` 统一组装（头像、昵称、性别、年龄、城市、学校、职业、前 3 标签、当前状态、online）。

**验收**：`PostVisibilityIT` 用 4 个用户（作者 A、好友 B、陌生人 C、被指定好友 D 后删除好友）验证：B 见 FRIENDS 帖、C 不见；D 在名单且是好友时见、解除好友后不见；过期帖所有人流里不见但 A 的 /api/me/posts 可见；C 拉黑 A 后双向流里不见。提交 `feat(post): post detail and plaza feed with visibility rules`。

### Task 2.4 点赞 / 收藏

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/posts/{id}/like` | 幂等点赞；返回 `{liked:true, likeCount}`；给作者发 POST_LIKE（非本人、首次点赞才发） |
| DELETE | `/api/posts/{id}/like` | 取消点赞；返回 `{liked:false, likeCount}` |
| POST / DELETE | `/api/posts/{id}/favorite` | 同上，通知 POST_FAVORITE，返回 `{favorited, favoriteCount}` |

校验可见性；`post_likes` 主键冲突视为已点赞（幂等）；计数用 `UPDATE posts SET like_count = like_count + 1 WHERE id=?` 同事务；取消时 `GREATEST(like_count-1,0)`。取消再点赞会再次通知（与 spec 一致）。

**验收**：集成测试点赞/取消/重复点赞计数正确；作者收到通知、自己点赞自己不通知。提交 `feat(post): likes and favorites with notifications`。

### Task 2.5 评论与二级回复

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/posts/{id}/comments?page=` | 一级评论分页（倒序或正序：按 `created_at ASC`），每条含 `replyCount` 与前 3 条回复 `topReplies[]` |
| GET | `/api/posts/{id}/comments/{rootId}/replies?page=` | 某根评论下全部二级回复（`created_at ASC`） |
| POST | `/api/posts/{id}/comments` | body `{content, rootId?, replyToUserId?}`；返回新评论 |
| DELETE | `/api/posts/{id}/comments/{commentId}` | 评论作者或动态作者可删 |

**规则：**
- 可见性校验（不可见帖不能评论/查看）；敏感词；`content` 1–500 字；频率 `limit:comment:{uid}:{yyyyMMdd}` 100/天。
- `rootId == null` → 一级评论：通知动态作者（非本人）POST_COMMENT；`comment_count+1`。
- `rootId != null` → 必须是一级评论且属于同一帖且未删；`replyToUserId` 缺省=root 作者；若提供，必须是 root 作者或该 root 下某条未删回复的作者；通知 `replyToUserId`（非本人）POST_REPLY；`comment_count+1`。
- 删除：一级评论逻辑删除 → 同事务使用条件更新（`WHERE id=? AND deleted=0` 与 `WHERE root_id=? AND deleted=0`），按**实际受影响行数**扣减 `comment_count -= 1 + 实际删除的回复数`；二级回复删除同理（仅受影响行数为 1 时 `comment_count -= 1`）。重复删除幂等返回成功。
- 评论列表过滤 `deleted=0` 且排除作者被封禁/与 viewer 拉黑的评论。

**验收**：`CommentFlowIT` 覆盖二级回复归属校验、通知对象（作者/被回复者/本人不通知）、删除级联与计数。提交 `feat(post): two-level comments`。

### Task 2.6 资料卡广场 + 用户主页

**Files:** `user/controller/PublicUserController.java`、`user/service/UserQueryService.java`、`user/dto/{UserCard,UserHomeResponse,ProfileSearchRequest}.java`、`user/mapper/UserQueryMapper.xml`

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/plaza/profiles?tagIds=&gender=&ageMin=&ageMax=&city=&keyword=&page=&pageSize=` | 资料卡广场 |
| GET | `/api/users/{id}` | 用户主页 |
| GET | `/api/users/online?ids=1,2,3` | 批量在线状态（Redis `ws:online:{id}` 存在性；Phase 2 恒 false，Phase 4 生效） |

**资料卡广场规则：** 排除自己、`status<>'ACTIVE'`、`onboarding_done=0`、拉黑双向；`tagIds` 多选 = 命中任一（EXISTS user_tags）；`gender` 精确；年龄由 `birthday` 计算（`ageMin/ageMax` 转生日区间，`birthday IS NOT NULL`）；`city` 精确、`school/major_or_job` 用 `keyword` 模糊；排序 `id DESC`（新用户在前）；每页 20。返回 `UserCard`（id、nickname、avatarUrl、gender、age、city、school、majorOrJob、bio、currentStatus、tags[前 3]、online）。首页无筛选时缓存 Redis 30s（可选）。

**用户主页 `UserHomeResponse`**：`profile(UserCard 全标签)` + `relation` ∈ {NONE, PENDING_OUT, PENDING_IN, FRIEND, BLOCKED_BY_ME} + `posts`（对该 viewer 可见的帖子，按流规则含过期过滤、不含私密；分页 10） 。目标不存在/被封禁/被任一方拉黑 → 404 `USER_NOT_FOUND`。

**验收**：`PlazaIT` 筛选（标签任一、性别、年龄、城市、关键字）、排除规则、主页关系态与动态过滤。提交 `feat(user): profile plaza and user home page`。

### Phase 2 验收清单
- [x] 发布/查看/点赞/收藏/评论全部接口可用，`PostVisibilityIT`、`CommentFlowIT`、`PlazaIT` 通过
- [x] `./mvnw.cmd test` 全绿（注意：Phase 2 实现 `GET /api/plaza/posts` 后，需把 `OnboardingGateIT.onboarded_user_passes_the_gate` 的断言从 404/40400 更新为 200/code 0）
- [x] 提交完成，spec 无遗漏项

---

## 4. Phase 3 — 好友与拉黑、聊天会话基础、队伍（M4 + M5）

**目标**：好友申请与好友关系、拉黑全效果、聊天会话/成员基础表操作（为 Phase 4 消息与 Phase 3 队伍群聊做准备）、队伍完整生命周期。

### Task 3.1 聊天会话基础（conversations / conversation_members）

**Files:** `chat/entity/{Conversation,ConversationMember,Message}.java`、`chat/mapper/{ConversationMapper,ConversationMemberMapper,MessageMapper}.java`、`chat/service/ConversationService.java`、`chat/ChatType.java`（枚举放在 `Conversation.type`：PRIVATE/TEAM）

**方法（供 friend/team 调用）：**
- `Conversation ensurePrivate(Long userA, Long userB)`：规整 a<b；查 `type=PRIVATE AND user_a_id=a AND user_b_id=b`，不存在则插入 `conversations`（last_message_at=null）+ 两条 `conversation_members`（last_read_message_id=0, history_from_message_id=0, stranger_msg_count=0）；并发冲突捕获唯一键后重查。唯一索引 `uk_conv_private(type,user_a_id,user_b_id)`。
- `Conversation ensureTeam(Long teamId)`：同样按 `type=TEAM, team_id` 唯一；`addMember(teamId, userId)`：`history_from_message_id = COALESCE((SELECT MAX(id) FROM messages WHERE conversation_id=?),0)`、`last_read_message_id = history_from_message_id`、`stranger_msg_count=0`（幂等插入）。
- `List<Long> memberIds(Long conversationId)`、`removeMember(conversationId, userId)`、`boolean isMember(...)`。

**测试**：`ConversationServiceIT`（私聊复用同一会话；群聊新成员 history_from_message_id 等于当前最新消息 id）。提交 `feat(chat): conversation and membership foundation`。

### Task 3.2 好友申请流程

**Files:** `friend/entity/{FriendRequest,Friendship,Block}.java`、`friend/mapper/*.java`、`friend/service/{FriendService,BlockService,FriendshipService}.java`、`friend/controller/FriendController.java`、`friend/dto/*.java`

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/friends/requests` | body `{toUserId, message?}`，message ≤100 字 |
| GET | `/api/friends/requests?type=received\|sent&page=` | 收到/发出列表（含对方 UserCard、message、status、createdAt、handledAt） |
| POST | `/api/friends/requests/{id}/accept` | 被申请方同意 |
| POST | `/api/friends/requests/{id}/reject` | 被申请方拒绝 |
| POST | `/api/friends/requests/{id}/cancel` | 申请方撤回 |
| GET | `/api/friends` | 好友列表（UserCard + online） |
| DELETE | `/api/friends/{userId}` | 删除好友（静默） |
| POST | `/api/blocks/{userId}` | 拉黑 |
| DELETE | `/api/blocks/{userId}` | 解除拉黑 |
| GET | `/api/blocks` | 黑名单列表 |

**申请规则（按序）：** 目标存在且 ACTIVE、非自己 → 非好友（`ALREADY_FRIEND`）→ 拉黑双向任一（`BLOCKED`）→ 存在反向 PENDING（`REVERSE_PENDING`）→ 频率 30/天 → 好友数量上限 500（对方好友数 ≥500 → `FRIEND_LIMIT`）→ 本方向已有记录：PENDING 则 `REQUEST_PENDING`；否则把旧记录更新为 `PENDING`（更新 message/created_at/handled_at=null）。通知对方 FRIEND_REQUEST。
**同意：** 仅 `to_user_id==me` 且 PENDING；再校验未拉黑/未被封禁；置 ACCEPTED；插入 `friendships`（a<b，幂等）；`conversationService.ensurePrivate(a,b)`；通知申请方 FRIEND_ACCEPTED。
**拒绝：** 仅被申请方且 PENDING → REJECTED，通知申请方 FRIEND_REJECTED。
**撤回：** 仅申请方且 PENDING → CANCELLED。
**删除好友：** 删除 `friendships` 行（静默，不删会话）。
**拉黑（事务）：** 插入 block → 删除双方 friendship → 双方 PENDING 申请置 CANCELLED → 不删会话；**解除拉黑**：删除 block。被拉黑后：广场/主页/搜索/推荐由各查询的 blocks 过滤生效；发好友申请被 `BLOCKED` 拒；私聊发送在 Phase 4 校验 `BLOCKED`。

**验收**：`FriendFlowIT`（申请→同意→好友+私聊会话创建；拒绝→FRIEND_REJECTED 通知；撤回；反向 PENDING；拉黑解除好友并取消 PENDING；删除好友后重新申请）。提交 `feat(friend): friend requests, friendships and blocks`。

### Task 3.3 队伍实体与创建/编辑/详情/列表/搜索/我的

**Files:** `team/entity/{Team,TeamMember,TeamJoinRequest,TeamLike,TeamFavorite}.java`、`team/mapper/*`、`team/service/{TeamService,TeamQueryService}.java`、`team/controller/TeamController.java`、`team/dto/*.java`

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/teams` | 创建 |
| PUT | `/api/teams/{id}` | 队长编辑 |
| GET | `/api/teams?page=` | 列表（公开 + 我可见的私密） |
| GET | `/api/teams/search?keyword=&page=` | 按标题搜索（默认列表逻辑） |
| GET | `/api/teams/mine?role=created\|joined` | 我的队伍 |
| GET | `/api/teams/{id}` | 详情 |
| PUT | `/api/teams/{id}/announcement` | 发/改公告 |

**创建校验：** 标题 1–30 字必填；描述 ≤500；封面 URL 以 `/uploads/` 开头；时间/地点选填（地点 ≤100）；`visibility`、`join_type` 枚举；APPROVAL → `joinQuestion` 1–100 字必填；PASSWORD → `password` 6–20 位，存 BCrypt；`maxMembers` 空=不限，否则 2–500；敏感词（标题/描述/公告）；事务：insert teams + insert team_members(leader) + `conversationService.ensureTeam` + `addMember(leader)`。
**编辑：** 仅队长；同创建校验；`maxMembers != null && maxMembers < 当前成员数` → 400 `MAX_MEMBERS_TOO_SMALL`；修改 `join_type` 需要重新提供对应 password/joinQuestion（否则清空旧值）。
**列表/搜索可见性：** `status='ACTIVE'`；隐藏规则 `event_time IS NOT NULL AND event_time < UTC_TIMESTAMP() - INTERVAL 3 DAY`；可见 = PUBLIC 所有人 ∪ PRIVATE 且 (leader=me ∪ leader 是我好友) ∪ 我已加入的（`team_members` 含我）；`ended = event_time IS NOT NULL AND event_time < UTC_TIMESTAMP()`；排序 `created_at DESC`；每页 20。卡片 `TeamCard{id,title,coverUrl,leader(UserCard),memberCount,maxMembers,eventTime,location,visibility,joinType,ended,likeCount,favoriteCount,liked,favorited,myRole}`。
**详情 `TeamDetail`：** 卡片全量 + `description` + `announcement` + `members[]`(UserCard + role) + `myRole` ∈ NONE/PENDING/MEMBER/LEADER + `pendingRequestCount`(仅队长) + `dissolved` 标记。权限：不存在/已解散 → 404 TEAM_NOT_FOUND；PRIVATE 且非队长/非好友/非成员 → 403 PRIVATE_FORBIDDEN。已解散队伍仅原成员可查看详情（群聊历史入口），其他 404。
**我的队伍：** `created` = 我当队长的全部 ACTIVE；`joined` = 我作为 MEMBER 加入的 ACTIVE。

**验收**：`TeamCrudIT`（创建默认成为队长+群聊会话创建；上限校验；编辑权限；私密可见性矩阵；过期 3 天隐藏规则——用 mapper 直接构造过期数据；搜索）。提交 `feat(team): team CRUD, visibility and listing`。

### Task 3.4 加入 / 退出 / 审批 / 移除 / 解散 / 点赞收藏 / 我的点赞收藏

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/teams/{id}/join` | body `{password?}`；仅 OPEN / PASSWORD 可直接加入 |
| POST | `/api/teams/{id}/join-requests` | body `{answer}`；仅 APPROVAL |
| DELETE | `/api/teams/{id}/join-requests/{reqId}` | 申请人撤回 |
| GET | `/api/teams/{id}/join-requests?status=PENDING\|HANDLED&page=` | 队长查看申请（含申请人 UserCard + answer） |
| POST | `/api/teams/{id}/join-requests/{reqId}/approve` / `.../reject` | 队长审批 |
| DELETE | `/api/teams/{id}/members/{userId}` | 队长移除成员 |
| DELETE | `/api/teams/{id}/members/me` | 自己退出（队长不可） |
| POST | `/api/teams/{id}/dissolve` | 队长解散 |
| POST / DELETE | `/api/teams/{id}/like`、`/api/teams/{id}/favorite` | 点赞/收藏切换 |
| GET | `/api/me/liked/teams?page=`、`/api/me/favorites/teams?page=` | 过滤不可见/已解散 |

**加入公共校验（事务 + Redis 锁 `lock:team:{id}`，锁 TTL 5s，`tryLock` 失败返回 RATE_LIMITED）：** 队伍 ACTIVE（否则 TEAM_DISSOLVED/TEAM_NOT_FOUND）、未结束（`ended` → TEAM_ENDED）、非成员（ALREADY_MEMBER）、PRIVATE 时是队长好友（PRIVATE_FORBIDDEN）、人数未满（maxMembers != null 且 count >= max → TEAM_FULL）。NEW member insert 后 `conversationService.addMember(teamId, uid)`。
- **OPEN**：校验后直接入队。
- **PASSWORD**：`passwordEncoder.matches(req.password, team.passwordHash)` 否则 WRONG_PASSWORD；通过后入队。
- **APPROVAL**：`join` 接口调用 → 400 NOT_APPROVAL_TEAM 类似错误（用 BAD_REQUEST）；`join-requests` 校验 answer 1–200 字、无已有 PENDING（JOIN_PENDING）、不在队内；插入 PENDING，通知队长 TEAM_APPLY。**approve**：仅队长；申请必须 PENDING；再次做公共校验（满员/已结束/关系），通过 → member + conversation add + 申请 APPROVED + 通知申请人 TEAM_APPROVED；**reject** → REJECTED + 通知 TEAM_REJECTED。
- **移除成员**：队长且目标非队长（400 BAD_REQUEST）；删 team_members + conversation removeMember + 通知 TEAM_REMOVED。
- **退出**：队长 → LEADER_CANNOT_LEAVE；删 team_members + removeMember。
- **解散**：队长；`status=DISSOLVED`；给所有非队长成员发 TEAM_DISSOLVED；不删会话成员（历史只读）。
- **点赞/收藏**：校验可见（存在、ACTIVE、对 viewer 可见原则：PUBLIC 或（PRIVATE 且队长好友/成员））；幂等插入/删除 + 计数 ±1；通知队长（非本人）TEAM_LIKE / TEAM_FAVORITE。
- **我的点赞/收藏队伍**：按时间倒序 join teams，过滤 `status='ACTIVE'` 且对 viewer 仍可见（PRIVATE 需仍是队长好友或曾是成员），隐藏过期超 3 天。

**验收**：`TeamJoinFlowIT`（OPEN 直接加入；PASSWORD 正确/错误；APPROVAL 申请→拒绝→再申请→同意；满员拒绝（maxMembers=3 时第 3 人加入后第 4 人被拒）；过期后加入 TEAM_ENDED；解散后群聊会话仍在但成员标记失效；移除/退出权限；点赞收藏计数与通知）。提交 `feat(team): join flows, approvals, membership and likes`。

### Phase 3 验收清单
- [x] 好友、拉黑、队伍全部接口与测试通过；会话基础服务就绪
- [x] `./mvnw.cmd test` 全绿并提交

---

## 5. Phase 4 — 聊天/WS/通知 + 推荐/搜索（M6 + M7）

### Task 4.1 消息 REST + 陌生人额度

**Files:** `chat/service/MessageService.java`、`chat/controller/ChatController.java`、`chat/dto/*.java`

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/chat/conversations?page=` | 会话列表 |
| POST | `/api/chat/private/{userId}` | 取得/创建与某人的私聊会话，返回 `{conversationId}`（对方不存在/封禁/拉黑 → 404/403） |
| GET | `/api/chat/conversations/{id}/messages?beforeId=&limit=30` | 历史（`id > history_from_message_id`、`id < beforeId`，倒序取再正序返回；仅成员） |
| POST | `/api/chat/conversations/{id}/read` | body `{lastReadMessageId}`（只增不减） |

**会话列表项 `ConversationItem`：** `{id, type, peer(UserCard|团队摘要), lastMessage{type,content,senderId,createdAt}, unread, isFriend, strangerRemaining（私聊非好友时=3-stranger_msg_count，否则 null）, teamDissolved, updatedAt}`；按 `last_message_at DESC NULLS LAST, id DESC`。私聊对端为 chat 另一方；群聊取队伍标题/封面/是否解散。未读数 = `messages where conversation_id=? and id > last_read_message_id and sender_id <> me`。

**`MessageService.send(userId, conversationId, clientMsgId, type, content)`（REST 与 WS 共用）：**
1. 会话存在 & 是成员（NOT_CONVERSATION_MEMBER）→ 用户 ACTIVE。
2. 私聊：判断是否好友（查 friendships）。非好友：`type==TEXT` 否则 STRANGER_NO_IMAGE；`content.strip().length() ∈ [1,30]` 否则 MSG_TOO_LONG；`stranger_msg_count < 3` 否则 NOT_FRIEND_LIMIT；存在拉黑任一 → BLOCKED。好友：`strip().length() ∈ [1,1000]`；IMAGE 时 content 以 `/uploads/` 开头。
3. 群聊：队伍 ACTIVE 否则 TEAM_CHAT_READONLY；`content.strip().length() ∈ [1,1000]`。
4. 频率 `limit:ws-msg:{uid}` 30/10s。
5. 幂等：先查 `messages(sender_id, client_msg_id)` 存在则直接返回；插入捕获唯一键冲突再查返回。
6. 事务内：insert messages → `UPDATE conversations SET last_message_at=UTC_TIMESTAMP() WHERE id=?` → 非好友私聊 `UPDATE conversation_members SET stranger_msg_count=stranger_msg_count+1 WHERE conversation_id=? AND user_id=?`。返回 `MessageDto{id, conversationId, senderId, type, content, clientMsgId, createdAt}`。

**验收**：`ChatFlowIT`（陌生人私聊：文字 30 字内 3 条成功、第 4 条 50001；31 字 50002；图片 50003；成为好友后可发图与 1000 字；未读与已读；群聊新成员只看到 `id > history_from_message_id` 的消息；非成员 403/404；拉黑后发送失败）。提交 `feat(chat): messages, stranger quota and unread`。

### Task 4.2 WebSocket 实时通道

**Files:** `ws/{WebSocketConfig,AuthHandshakeInterceptor,UniWebSocketHandler,WsSessionRegistry,WsMessage}.java`、`ws/WsPusher.java`

**要点：**
- `WebSocketConfig implements WebSocketConfigurer`：`registry.addHandler(handler, "/ws").addInterceptors(authHandshakeInterceptor).setAllowedOriginPatterns("*")`；`@EnableWebSocket`。
- `AuthHandshakeInterceptor.beforeHandshake`：取 query `token` → `SessionService.validate` 且校验用户 `ACTIVE`、`onboarding_done=1` → 有效把 `userId` 放入 attributes 返回 true，否则 false（拒绝握手）。Security 白名单 `/ws/**`。
- `WsSessionRegistry`：`ConcurrentHashMap<Long, Set<WebSocketSession>>`；连接时加入并 `SADD ws:online:{userId}` + `EXPIRE 90s`（heartbeat 续期）；断开时移除，无连接时 `DEL`；`boolean isOnline(userId)`；`sendToUser(userId, payload)` 序列化 JSON 逐个会话发送（线程安全同步发送）。
- `UniWebSocketHandler.handleTextMessage`：解析 `{type, ...}`：`PING`→回 `{"type":"PONG"}`；`CHAT_SEND{clientMsgId, conversationId, type, content}`→ 调 `MessageService.send` → 成功回发送者 `CHAT_ACK{clientMsgId, messageId, createdAt}`，再对 `conversationService.memberIds` 中在线用户（含发送者其他设备）推 `CHAT_MSG{message}`；`READ{conversationId,lastReadMessageId}`→ 调 read 服务。异常统一回 `ERROR{code,message}`。
- 心跳超时：`@Scheduled(fixedDelay=30000)` 清理 `lastActive` 超 60s 的会话（`WebSocketSession.close()`）。
- `WsPusher.pushNotification(userId, NotificationDto)`：`sendToUser(userId, {"type":"NOTIFY","notification":...})`；`NotificationService.create` 在插入成功后调用（注入 `ObjectProvider<WsPusher>` 避免循环依赖）。

**验收**：`WebSocketIT`（无 token/坏 token 握手失败；带 token 连接后发送 CHAT_SEND 收到 CHAT_ACK 与 CHAT_MSG；在线用户收到其他互动触发的 NOTIFY）。使用 `StandardWebSocketClient`（`spring-websocket` 自带）编写测试。提交 `feat(ws): websocket channel for chat and notifications`。

### Task 4.3 通知 REST

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/notifications?page=` | 列表（倒序，含 `actor` UserCard 精简、type、content、targetType、targetId、isRead、createdAt） |
| GET | `/api/notifications/unread-count` | `{count}`（仅通知未读；聊天未读由会话列表聚合，客户端自行合计） |
| POST | `/api/notifications/{id}/read` | 单条已读（仅本人） |
| POST | `/api/notifications/read-all` | 全部已读 |

**验收**：`NotificationIT`：互动产生通知→未读数→单条/全部已读；越权读他人通知 404。提交 `feat(notification): notification list, unread and read APIs`。

### Task 4.4 推荐

**Files:** `recommend/service/{RecommendService,RecommendScorer}.java`、`recommend/controller/RecommendController.java`、`recommend/dto/RecommendItem.java`、`recommend/service/RecommendCache.java`

**API：** `GET /api/recommendations?refresh=false` → `{list: RecommendItem[]}`，`RecommendItem{user(UserCard), score, reason}`；最多 20 条。

**打分（`RecommendScorer`，纯函数便于单测）：**
```
score = round(100 * |T_u ∩ T_v| / |T_u ∪ T_v|)   // Jaccard，标签按 name 归一化
+ (sameSchool ? 20 : 0) + (sameCity ? 10 : 0) + (sameMajorOrJob ? 10 : 0) + (|age_u - age_v| <= 3 且两者都有生日 ? 5 : 0)
reason: 共同标签 ≥1 → "你们都喜欢 {共同标签前2个，顿号分隔}"；
        否则 sameSchool → "你们都来自 {school}"；否则 sameCity → "你们都在 {city}"；否则 "你们都是 {majorOrJob}"（仅靠年龄加分且无其他理由则不展示 → 过滤掉无理由候选）
```
**候选过滤：** ACTIVE、onboarding_done=1、非自己、非好友、无 PENDING 好友申请（双向）、无拉黑（双向）。**标签不足 3 个**：仍返回但 `hint="完善标签让推荐更准"`（响应加 `needMoreTags: bool`）。
**缓存：** Redis `rec:{viewerId}` 存 JSON 结果 TTL 300s；`refresh=true` 跳过缓存并重算。失效：`RecommendCache.evict(userId)` 在资料/标签更新、好友申请创建/处理、好友删除、拉黑/解除、用户封禁后调用（同时清双方）。

**验收**：`RecommendScorerTest` 单测（Jaccard、各项加成、理由优先级、无理由过滤）；`RecommendIT`（排除好友/拉黑/申请中；缓存命中与 refresh；成为好友后缓存失效不再出现）。提交 `feat(recommend): similarity scoring with reasons and cache`。

### Task 4.5 搜索 + 标签用户列表

**API：**
| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/search/users?keyword=&page=` | 用户名/昵称/标签名 LIKE；排除自己、封禁、拉黑双向；返回 UserCard + relation |
| GET | `/api/search/teams?keyword=&page=` | 标题 LIKE；复用队伍列表可见性/过期隐藏规则 |
| GET | `/api/search/tags?keyword=` | 标签名 LIke（最多 20，带 `userCount`） |
| GET | `/api/tags/{id}/users?page=` | 某标签下用户（同资料卡广场排除规则） |

`keyword` 去空白后为空 → 400；长度 ≤30。

**验收**：`SearchIT` 三类搜索与排除规则。提交 `feat(search): users, teams, tags search`。

### Phase 4 验收清单
- [x] 消息、额度、WS、通知、推荐、搜索接口与测试全部通过
- [x] 用 `websocat`/客户端或测试验证 WS 端到端；`./mvnw.cmd test` 全绿

---

## 6. Phase 5 — 举报与管理后台 API（M8）

### Task 5.1 举报提交

**Files:** `moderation/entity/Report.java`、`moderation/mapper/ReportMapper.java`、`moderation/service/ReportService.java`、`moderation/controller/ReportController.java`

**API：** `POST /api/reports` body `{targetType: USER|POST|COMMENT|TEAM, targetId, reason, description?}`。
**规则：** reason ∈ {SPAM 垃圾广告, ADULT 色情低俗, ABUSE 人身攻击, FRAUD 诈骗, OTHER 其他}；description ≤300；目标必须存在且对举报人可见（不可见按 404 处理，防止探测）；唯一约束 `(reporter_id,target_type,target_id)` 冲突 → `ALREADY_REPORTED`。成功返回 `{id, status:"PENDING"}`。

### Task 5.2 封禁联动服务

**Files:** `moderation/service/ModerationService.java`

`banUser(adminId, userId)`：非 ADMIN 目标（`CANNOT_BAN_ADMIN`）；`users.status='BANNED'`；`sessionService.revokeAll(userId)`；查出其 `leader_id=userId AND status='ACTIVE'` 的队伍逐个 `teamService.dissolveByAdmin(teamId)`（发 TEAM_DISSOLVED 通知）；其内容无需物理处理（各查询已过滤 BANNED 作者）。`unbanUser`：恢复 ACTIVE。

### Task 5.3 管理后台 API

**Files:** `admin/controller/AdminController.java`、`admin/service/AdminQueryService.java`、`admin/dto/*.java`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/admin/overview` | `{userCount, postCount(未删), teamCount(ACTIVE), pendingReportCount}` |
| GET | `/api/admin/reports?status=&page=` | 举报列表（含对象摘要/作者/举报人/时间） |
| POST | `/api/admin/reports/{id}/handle` | body `{action: DISMISS\|DELETE_CONTENT\|BAN_USER\|DISSOLVE_TEAM}` |
| GET | `/api/admin/users?keyword=&status=&page=` | 用户列表（含手机号） |
| POST | `/api/admin/users/{id}/ban` / `/unban` | 封禁/解封 |
| GET | `/api/admin/posts?keyword=&page=` | 动态列表（含已删） |
| DELETE | `/api/admin/posts/{id}` | 下架（逻辑删除） |
| GET | `/api/admin/teams?keyword=&page=` | 队伍列表 |
| POST | `/api/admin/teams/{id}/dissolve` | 解散 |
| GET | `/api/admin/tags?onlyCustom=true` | 自定义标签列表（含使用人数） |
| DELETE | `/api/admin/tags/{id}` | 删除自定义标签（`is_preset=1` → 400；同时删 `user_tags` 关联） |

**举报处理规则（事务）：** 仅 PENDING 可处理（否则 `REPORT_NOT_PENDING`）；校验 `(targetType, action)` 合法组合（如对 `POST` 传 `DISSOLVE_TEAM` 返回 400 `BAD_REQUEST`）；`DISMISS` → status=DISMISSED；`DELETE_CONTENT` → 目标为 POST（逻辑删，含评论一并不可见）/COMMENT（按评论删除规则）/USER（封禁）/TEAM（解散），status=HANDLED；`BAN_USER` → 封禁目标用户或内容作者，HANDLED；`DISSOLVE_TEAM` → 解散目标队伍，HANDLED；记录 `handler_id/handle_action/handled_at`。

**验收**：`ReportAdminIT`（重复举报 409；越权访问 admin 接口 403；处理举报四种动作；封禁联动踢会话 + 解散队伍；解封；下架动态；删除标签级联）。提交 `feat(admin): moderation and admin APIs`。

### Phase 5 验收清单
- [x] 举报与管理后台接口全部通过测试；`./mvnw.cmd test` 全绿并提交

---

## 7. Phase 6 — Flutter App 与管理后台接入（M9 + M10）

**通用策略（spec §8）：** 保留 `unilink-app-code/` 现有视觉层与 `MaterialApp.routes` 命名路由；新增 `lib/core/`（dio 客户端、安全存储、WS 客户端、统一错误）与 `lib/features/<模块>/`（model + repository + Riverpod providers）；逐屏把硬编码假数据替换为 provider 数据，按 IA 第五节补齐空态/加载/错误/成功态；`flutter analyze` 保持 0 error，`flutter test` 通过。

### Task 6.1 core：配置、dio 客户端、Token 存储、401 处理

**Files (unilink-app-code/lib/core/):** `config/app_config.dart`（`API_BASE_URL` 通过 `--dart-define` 默认 `http://localhost:8080`，说明 Android 模拟器用 `http://10.0.2.2:8080`）、`network/api_client.dart`（dio + 拦截器：挂 Bearer、解包 `{code,message,data}`、非 0 抛 `ApiException(code,message)`、401 清 token 并跳 `/login`）、`storage/token_storage.dart`（flutter_secure_storage 存 token；Web 端可用 shared_preferences 兜底实现）、`network/api_exception.dart`。
**pubspec 新增：** `flutter_riverpod`、`dio`、`web_socket_channel`、`flutter_secure_storage`、`image_picker`。
**验收**：`flutter analyze` 0 error；单元测试 `api_client_test.dart`（mock Dio adapter：解包成功响应/抛出业务异常）。

### Task 6.2 登录态与认证接入（splash / login / register / onboarding）

- `features/auth/`：`auth_repository.dart`（register/login/logout/me）、`session_controller.dart`（Riverpod `AsyncNotifier<AuthState>`：`unknown / unauthenticated / needsOnboarding(user) / authenticated(user)`）。
- 启动页：读 token → 调 `/api/auth/me` → 按状态跳转 `/plaza`、`/onboarding`、`/login`。
- 登录页/注册页：调真实接口，错误 message 直接展示（含锁定提示）；注册成功 → `/onboarding-flow` 或 `/onboarding`。
- 引导页：`GET /api/tags` 拉标签库渲染；`PUT /api/users/me/onboarding{tagIds, customTags, currentStatus}`；成功后刷新会话 → `/plaza`。
- 退出登录：`POST /api/auth/logout` → 清本地 → `/login`。

### Task 6.3 我的/资料/设置接入

- 我的页、编辑资料（`PUT /api/users/me/profile`、`PUT /api/users/me/tags`、头像上传 `POST /api/files/upload` + 更新）、我的动态/我的点赞/我的收藏（`/api/me/...`，动态与队伍的点赞收藏共用页签数据源）、设置（补填邮箱 `PUT /api/users/me/email`）、修改密码、黑名单（列表/解除）、好友/好友申请（见 6.4）。

### Task 6.4 广场 / 动态 / 用户主页 / 搜索 / 推荐接入

- 资料卡广场（分页 + 筛选面板参数化请求）；用户主页（`GET /api/users/{id}` + 关系态按钮：加好友/私聊/举报/拉黑）；动态流、动态详情（点赞/收藏/评论/二级回复/删除）、发布（图片上传 + 可见性 + 指定好友选择器读好友列表 + 过期时间）；搜索三 Tab；标签用户列表；推荐页（`GET /api/recommendations`，`needMoreTags` 提示条）。

### Task 6.5 好友接入

- 好友申请页（收到/发出/同意/拒绝/撤回）、好友列表、加好友弹窗（POST /api/friends/requests）、删除好友、拉黑/解除、举报页提交。

### Task 6.6 队伍接入

- 队伍列表/搜索/我的队伍、创建/编辑（封面上传）、详情（加入三方式弹窗、审核中撤回、队长审批页、公告编辑、移除成员、解散确认、点赞/收藏）、已结束/已解散状态、私密无权错误展示。

### Task 6.7 聊天 / 通知 / WS 接入

- `core/ws/ws_client.dart`：连接 `/ws?token=`、30s PING、断线指数退避重连（1s→2s→4s…上限 30s）、事件广播流（`Stream<WsEvent>`）；`wsStatusProvider`。
- 聊天页（私聊）：REST 历史 + WS 发送（`clientMsgId` 随机串）+ `CHAT_ACK`/`CHAT_MSG` 更新；陌生人额度横幅（剩余条数来自会话项 `strangerRemaining`）、额度用尽禁用输入 + 加好友按钮；成为好友后图片按钮可用（image_picker → 上传 → IMAGE 发送）。
- 群聊页：同聊天页复用（conversationId 来自队伍详情/会话列表）；已解散只读横幅。
- 会话列表（消息 Tab）：`GET /api/chat/conversations` + 未读角标；进入聊天调 `/read`。
- 通知 Tab：`GET /api/notifications`、未读红点、点击跳转对应页面并已读、全部已读；监听 WS `NOTIFY` 实时刷新与角标。
- 底部「消息」Tab 红点 = 聊天未读总数 + 通知未读数。

### Task 6.8 管理后台（unilink-admin-code）接入

- 新增轻量 `lib/api/admin_api.dart`（dio，base 同后端，token 存 secure storage/shared_preferences）+ `lib/state/admin_store.dart`（ChangeNotifier 即可）。
- 7 屏替换演示数据：登录（`POST /api/auth/login`，校验 role=ADMIN）、概览、举报管理（筛选 + 处理弹窗调 `/handle`）、用户管理（搜索/封禁/解封）、动态管理（下架）、队伍管理（解散）、标签管理（删除）；401 回登录页。

### Task 6.9 端到端冒烟与收尾

**双账号 E2E 清单（A、B 两个账号，外加管理员）：**
1. A 注册→引导（≥3 标签）→进入广场；B 注册→引导
2. B 在资料卡广场筛选找到 A → 用户主页 → 私聊（3 条 30 字内成功，第 4 条被拦；发图被拦）→ 聊天页点加好友 → A 收到通知 → 同意 → 双方好友列表出现；A/B 私聊不限、可发图
3. B 发公开动态 + 一张图 → A 在广场动态流看到 → 点赞/收藏/评论 → B 收到通知；B 发「仅好友可见」动态 → 陌生人 C 看不到、A 看到
4. A 创建公开-自由加入队伍 → B 列表看到 → 加入 → 群聊互发消息
5. A 创建公开-答题审核队伍（问题）→ B 答题申请 → A 在审批页同意 → B 入队进群聊；再测密码队伍（错密码/对密码）
6. A 推荐页看到 B（已是好友后消失/换人）；搜索用户/队伍/标签
7. A 举报 B 的动态 → 管理员后台处理举报（下架）→ App 端动态不可见
8. 管理员封禁 C → C 被踢下线、无法登录
9. `flutter analyze` 0 error；`flutter test` 通过；管理后台 `flutter analyze` 0 error

### Phase 6 验收清单
- [x] 上面 9 条端到端清单全部通过并记录结果（2026-12-24 实测：live E2E 三段 `part1` → Admin `part2` → `part3` 全绿；修复 `ApiClient.uploadFile` 魔数/`Content-Type` 与 `RecommendItemModel.reason` 解析两处真实缺陷；后端 90/90、App `flutter analyze` 0 error/0 warning 与 12/12 测试、Admin `flutter analyze` 0 error/0 warning 与 4/4 测试通过）
- [x] App 与管理后台无演示级硬编码数据残留（全局排查并清理 `ArtPanel`/`FeedPostCard`/`goOrToast`/`showFriendRequestSheet` 遗留分支/`SavedPostCard` 默认示例文案；审计 0 命中）

---

## 8. 风险与注意事项

1. **本地无 Docker（已适配）**：集成测试与本地运行直接使用本机 MySQL 8（`unilink` / `unilink_test`）与本地 Redis 3.2.100；仅使用 Redis 基础命令（SET/GET/INCR/EXPIRE/DEL/SADD/SREM/SMEMBERS/TTL，兼容 3.2 与 7）；`docker-compose.yml` 为后续部署/标准环境预留。
2. **Windows 换行/编码**：Flyway SQL、`sensitive-words.txt` 统一 UTF-8（无 BOM）；Git Bash 下运行 `./mvnw.cmd`。
3. **Flutter 不在 PATH**：一律用 `C:\Flutter\flutter\bin\flutter.bat`（Git Bash 中 `/c/Flutter/flutter/bin/flutter.bat`）。
4. **原 UI 路由基于 `MaterialApp.routes`**：新增页面跳转沿用 `Navigator.pushNamed`，不要引入 go_router（spec §8 决定）。
5. **管理后台沿用 Flutter Web**：不实现 Thymeleaf 页面（spec §4.7 修订）。
6. **时间字段**：全部 `LocalDateTime` 按 UTC 处理（`LocalDateTime.now(ZoneOffset.UTC)`），JDBC URL 强制 `connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true`，SQL 中统一用 `UTC_TIMESTAMP()` 或 Java 传入 UTC 参数（禁用 `NOW()`）；测试中构造过期数据用相对 `LocalDateTime.now(ZoneOffset.UTC)`。
7. **并发容量**：加入队伍用 Redis 分布式锁 + DB 事务；锁不可用（Redis 异常）时直接报错而非放行。
8. **Redis 键前缀**统一：`session:`、`user:sessions:`、`ws:online:`、`rec:`、`login:fail:`、`limit:`、`lock:team:`、`feed:posts:`。
9. **通知类型数量**：14 类（已修订 spec/图表，新增 FRIEND_REJECTED）。
10. **陌生人额度**：`stranger_msg_count` 只在非好友状态发送时 +1；成为好友/解除好友均不重置。

---

## 9. 完成定义（DoD，每个 Phase 适用）

- 对应任务的集成/单元测试全部通过（`./mvnw.cmd test`）
- 新增接口在 Swagger 可见、请求/响应符合 §2.2
- 权限/可见性/越权路径有测试覆盖
- 代码按模块分包、无跨模块直接访问对方表
- 已有明确提交记录；计划勾选状态已更新
