# Phase 2 — 广场与动态（M3）执行级实施计划

> **依据**：`docs/superpowers/specs/2026-12-18-unilink-design.md`（§5、§6.5、§6.9、§6.11）、`docs/superpowers/plans/2026-12-18-unilink-master-plan.md`（§2–§3）。

**Goal:** 完成资料卡广场、用户主页、动态全流程（发布/可见性/详情/广场流/首页缓存/点赞/收藏/二级评论/我的动态/我的点赞/我的收藏）及通知表写入基础，通过全部单元与集成测试。

**环境约定：** 本机 MySQL 8 服务（`unilink` / `unilink_test`）与本地 Redis 3.2.100（测试使用 db 1，仅用基础命令）；所有时间统一 UTC（Java `LocalDateTime.now(ZoneOffset.UTC)` / `LocalDate.now(ZoneOffset.UTC)`，SQL `UTC_TIMESTAMP()`，禁止 `NOW()`）；MyBatis XML 统一放在 `backend/src/main/resources/com/unilink/<module>/mapper/` 下。

---

## 任务清单

### Task 2.1 — 公共扩展 + 好友只读基础 + 通知写入基础 + 动态实体/Mapper/可见性判定
- [ ] 修改 `common/error/ErrorCode.java`：追加 `POST_NOT_FOUND(40402)`、`COMMENT_NOT_FOUND(40403)`、`POST_INVISIBLE(30001)`、`NOT_POST_AUTHOR(30002)`、`DAILY_LIMIT(30003)`。
- [ ] 新建 `common/ratelimit/RateLimiter.java`（Redis Lua 固定窗口限流）。
- [ ] 新建 `config/JacksonConfig.java`（支持无偏移与带 `Z`/偏移量的 ISO-8601 `LocalDateTime` 反序列化为 UTC）。
- [ ] 新建 `friend` 模块只读基础：`Friendship`、`Block`、`FriendRequest`、对应 Mapper、`UserRelation`、`RelationService`。
- [ ] 新建 `notification` 模块写入基础：`NotificationType`（14 类）、`TargetType`、`Notification`、`NotificationMapper`、`NotificationService.create`（忽略本人通知）。
- [ ] 扩展 `UserService`：`isActiveUser(Long)`、`getNickname(Long)`。
- [ ] 新建 `post` 模块：`PostVisibility`、6 个实体（`deleted` 不加 `@TableLogic`，联合主键不加 `@TableId`）、6 个 Mapper、`PostAccessService`。
- [ ] 单测：`PostAccessServiceTest`（≥14 条矩阵断言）。
- [ ] 验证：`.\mvnw.cmd test -Dtest=PostAccessServiceTest`；提交 `feat(post): 添加动态与通知基础实体及可见性判定矩阵`。

### Task 2.2 — `UserCardAssembler` + 发布 / 删除 / 我的动态 / 我的点赞 / 我的收藏
- [ ] 新建 `user/dto/UserCard.java`、`user/service/UserCardAssembler.java`（UTC 年龄、标签排序、Redis 在线状态）。
- [ ] 新建 `post/dto/{CreatePostRequest,PostCard,PostDetail}.java`。
- [ ] 新建 `src/main/resources/com/unilink/post/mapper/PostMapper.xml`（`selectLikedPosts`、`selectFavoritedPosts`）。
- [ ] 新建 `post/service/PostService.java`、`post/controller/PostController.java`（`POST /api/posts`、`DELETE /api/posts/{id}`）、`post/controller/MePostController.java`（`GET /api/me/posts`、`/api/me/liked/posts`、`/api/me/favorites/posts`）。
- [ ] 集成测试：`PostFlowIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=PostFlowIT`；提交 `feat(post): 实现动态发布删除与我的动态点赞收藏列表`。

### Task 2.3 — 动态详情 + 广场动态流 + 首页 Redis 缓存 + 更新门禁测试
- [ ] 扩展 `PostMapper.xml`：`selectFeed`、`selectUserHomePosts`。
- [ ] 新建 `post/service/FeedCacheEvictor.java`（版本号键 `feed:posts:p1:{globalVer}:{userVer}:{viewerId}`，TTL 30s）。
- [ ] 新增 `GET /api/posts/{id}` 与 `PlazaPostController`（`GET /api/plaza/posts`）。
- [ ] 更新 `security/OnboardingGateIT.java`：`onboarded_user_passes_the_gate` 断言从 `404/40400` 改为 `200/0`。
- [ ] 集成测试：`PostVisibilityIT`（4 账号完整矩阵）。
- [ ] 验证：`.\mvnw.cmd test -Dtest=PostVisibilityIT,OnboardingGateIT`；提交 `feat(post): 实现动态详情、广场动态流与可见性缓存`。

### Task 2.4 — 动态点赞与收藏（含通知写入）
- [ ] 新建 `post/dto/{LikeStatusResponse,FavoriteStatusResponse}.java`。
- [ ] 为 `PostLikeMapper`、`PostFavoriteMapper`、`PostMapper` 添加幂等 `insertIgnore`、条件删除与原子计数增减 SQL。
- [ ] 新增 `POST/DELETE /api/posts/{id}/like`、`POST/DELETE /api/posts/{id}/favorite`（首次成功触发 `POST_LIKE` / `POST_FAVORITE` 通知）。
- [ ] 集成测试：`PostInteractionIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=PostInteractionIT`；提交 `feat(post): 实现动态点赞收藏幂等切换与通知写入`。

### Task 2.5 — 一级评论与二级回复
- [ ] 新建 `post/dto/{CreateCommentRequest,ReplyDto,CommentDto}.java`。
- [ ] 为 `PostCommentMapper`、`PostMapper` 添加条件软删、级联软删与精确扣减 SQL。
- [ ] 新建 `post/service/PostCommentService.java`、`post/controller/PostCommentController.java`（4 个接口）。
- [ ] 集成测试：`CommentFlowIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=CommentFlowIT`；提交 `feat(post): 实现动态二级评论、通知与条件级联删除`。

### Task 2.6 — 资料卡广场 + 用户主页 + 批量在线状态
- [ ] 新建 `user/dto/{ProfileSearchRequest,UserHomeResponse}.java`。
- [ ] 新建 `user/mapper/UserQueryMapper.java` 与 `src/main/resources/com/unilink/user/mapper/UserQueryMapper.xml`（`selectPlazaUsers`）。
- [ ] 新建 `user/service/UserQueryService.java`、`user/controller/PublicUserController.java`（`GET /api/plaza/profiles`、`GET /api/users/{id}`、`GET /api/users/online`）。
- [ ] 集成测试：`PlazaIT`。
- [ ] 验证：`.\mvnw.cmd test -Dtest=PlazaIT`；提交 `feat(user): 实现资料卡广场筛选、用户主页与批量在线状态`。

---

## Phase 2 验收清单
- [ ] Task 2.1–2.6 全部完成并逐任务提交
- [ ] `.\mvnw.cmd test` 全量通过（Phase 1 + Phase 2）
- [ ] 更新 Master Plan §3 勾选状态与 `backend/README.md` 接口清单
