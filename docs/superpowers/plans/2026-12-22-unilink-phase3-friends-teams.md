# Phase 3 — 好友与拉黑、聊天会话基础、队伍（M4 + M5）执行级实施计划

> **依据**：`docs/superpowers/specs/2026-12-18-unilink-design.md`（§5、§6.3–6.4、§6.9、§6.11）、`docs/superpowers/plans/2026-12-18-unilink-master-plan.md`（§2、§4）。

**Goal:** 完成聊天会话与成员基础服务、好友申请/好友关系/拉黑联动、队伍全生命周期（CRUD、公告、可见性与过期 3 天隐藏规则、三种入队方式与分布式锁并发控制、审批、成员管理、解散、点赞/收藏与我的点赞/收藏队伍），并通过全部集成测试。

**环境约定：** 本机 MySQL 8 服务（`unilink` / `unilink_test`）与本地 Redis 3.2.100（测试使用 db 1，仅用基础命令）；所有时间统一 UTC（Java `LocalDateTime.now(ZoneOffset.UTC)`，SQL `UTC_TIMESTAMP()`，禁止 `NOW()`）；MyBatis XML 统一放在 `backend/src/main/resources/com/unilink/<module>/mapper/` 下。

---

## 任务清单

### Task 3.1 — 错误码扩展 + Redis 分布式锁 + 聊天会话基础（`chat` 模块）
- [x] 修改 `common/error/ErrorCode.java`：追加 19 个好友/队伍/申请错误码（`20001–20005`、`40404–40406`、`41001–41011`）。
- [x] 新建 `common/lock/RedisLockHelper.java`（`SET NX PX` + UUID token + Lua 安全解锁；Redis 异常 fail-closed）。
- [x] 新建 `chat/ChatType.java`、`chat/entity/{Conversation,ConversationMember,Message}.java`（`ConversationMember` 不加 `@TableId`）。
- [x] 新建 `chat/mapper/{ConversationMapper,ConversationMemberMapper,MessageMapper}.java`（幂等 `INSERT IGNORE` 与 `selectMaxIdByConversationId`）。
- [x] 新建 `chat/service/ConversationService.java`（`ensurePrivate`、`ensureTeam`、`findTeamConversationId`、`addTeamMember`、`removeTeamMember`、`removeMember`、`memberIds`、`isMember`）。
- [x] 集成测试：`ConversationServiceIT`。
- [x] 验证：`.\mvnw.cmd test -Dtest=ConversationServiceIT`；提交 `feat(chat): 实现聊天会话与成员基础服务及分布式锁工具`。

### Task 3.2 — 好友申请、好友列表与拉黑联动（`friend` 模块）
- [x] 扩展 `UserService.filterActiveUserIds(Collection<Long>)`。
- [x] 扩展 `FriendshipMapper`、`BlockMapper`、`FriendRequestMapper`（幂等插入、计数、条件状态更新与双向取消 `PENDING`）。
- [x] 新建 `friend/dto/{CreateFriendRequestDto,FriendRequestDto,BlockItemDto}.java`。
- [x] 新建 `friend/service/{FriendService,BlockService}.java`、`friend/controller/FriendController.java`（10 个接口）。
- [x] 集成测试：`FriendFlowIT`。
- [x] 验证：`.\mvnw.cmd test -Dtest=FriendFlowIT`；提交 `feat(friend): 实现好友申请、好友管理与拉黑联动`。

### Task 3.3 — 队伍实体与 CRUD / 列表 / 搜索 / 我的 / 详情 / 公告（`team` 模块）
- [x] 新建 `team/{TeamVisibility,TeamJoinType,TeamStatus,TeamMemberRole,TeamJoinRequestStatus}.java`。
- [x] 新建 `team/entity/{Team,TeamMember,TeamJoinRequest,TeamLike,TeamFavorite}.java`（`TeamLike` / `TeamFavorite` 不加 `@TableId`）。
- [x] 新建 `team/mapper/{TeamMapper,TeamMemberMapper,TeamJoinRequestMapper,TeamLikeMapper,TeamFavoriteMapper}.java` 及 `src/main/resources/com/unilink/team/mapper/TeamMapper.xml`。
- [x] 新建 `team/dto/{CreateTeamRequest,UpdateTeamRequest,UpdateAnnouncementRequest,TeamCard,TeamMemberDto,TeamDetail,TeamInteractionRow}.java`。
- [x] 新建 `team/service/{TeamQueryService,TeamService}.java`、`team/controller/TeamController.java`（7 个接口）。
- [x] 集成测试：`TeamCrudIT`。
- [x] 验证：`.\mvnw.cmd test -Dtest=TeamCrudIT`；提交 `feat(team): 实现队伍创建编辑、公告、列表搜索与可见性过期规则`。

### Task 3.4 — 入队三方式 / 审批 / 成员管理 / 解散 / 点赞收藏（含并发锁测试）
- [x] 新建 `team/dto/{JoinTeamRequest,CreateJoinRequestDto,TeamJoinRequestDto,TeamLikeResponse,TeamFavoriteResponse}.java`。
- [x] 扩展 `TeamService` 与 `TeamController`（入队、答题申请、撤回、申请列表、审批/拒绝、移除成员、退出、解散 + `dissolveByAdmin`、点赞/收藏）。
- [x] 新建 `team/controller/MeTeamController.java`（`GET /api/me/liked/teams`、`/api/me/favorites/teams`）。
- [x] 集成测试：`TeamJoinFlowIT`（含 `maxMembers=3` 多线程并发入队容量测试）。
- [x] 验证：`.\mvnw.cmd test -Dtest=TeamJoinFlowIT`；提交 `feat(team): 实现入队三方式、分布式锁审批、成员管理、解散与点赞收藏`。

---

## Phase 3 验收清单
- [x] Task 3.1–3.4 全部完成并逐任务提交
- [x] `.\mvnw.cmd test` 全量通过（Phase 1 + Phase 2 + Phase 3）
- [x] 更新 Master Plan §4 勾选状态与 `backend/README.md` 接口清单
