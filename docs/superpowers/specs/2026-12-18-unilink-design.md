# UniLink 设计文档（Spec）

- 日期：2026-12-18
- 状态：待用户评审
- 相关文档：[信息架构（IA）](../../design/information-architecture.md)
- 相关图表（`docs/diagrams/`）：
  - `system-architecture.drawio` — 系统架构图
  - `feature-structure.drawio` — 功能结构图
  - `er-diagram.drawio` — ER 图（23 张表）
  - `core-business-flow.drawio` — 核心业务流程图

---

## 1. 项目概述

**UniLink** 是一款面向所有人的陌生人交友社交 App（学生、职场人、老年人等均可使用）。与微信/QQ 必须先知道对方联系方式才能加好友不同，UniLink 像一个公共"广场/操场"：用户在广场上展示自己、寻找感兴趣的人，无需先知道联系方式即可建立联系。

核心玩法：

- **广场**：资料卡人墙 + 动态流（双 Tab）
- **推荐**：基于标签相似度的相似用户推荐，附推荐理由
- **好友**：申请 + 同意建立好友关系
- **聊天**：任何用户可私聊（陌生人有限额），好友不限；队伍群聊实时通信
- **队伍**：创建/加入队伍（公开/私密 × 自由/答题审核/密码），队内群聊与队长管理
- **安全治理**：拉黑、举报、封禁联动、Web 管理后台

阶段目标：**前期本地运行跑通全部功能，后期可平滑部署上线**。

## 2. 用户角色

| 角色 | 说明 | 权限边界 |
|---|---|---|
| 游客 | 未登录 | 仅登录/注册 |
| 新用户 | 已注册未完成引导 | 仅引导页（3~5 标签 + 当前状态）+ 退出登录 |
| 普通用户 | 完成引导的注册用户 | 全部社交功能 |
| 队长 | 普通用户身份属性 | 普通功能 + 自己队伍的管理权 |
| 管理员 | 管理后台账号（role=ADMIN） | 管理后台全部治理能力 |

## 3. 功能范围

详见 `docs/diagrams/feature-structure.drawio`，12 个功能模块：账号与资料、广场·资料卡、动态、好友、聊天、队伍、推荐、搜索、通知、我的、安全治理、管理后台（Web）。

## 4. 技术架构

### 4.1 总体架构

采用**模块化单体**：Flutter 客户端 + Spring Boot 单应用（按业务分包）+ MySQL 8 + Redis 7 + 本地文件存储；管理后台为独立的 Flutter Web 工程。详见 `docs/diagrams/system-architecture.drawio`。

```
Flutter App（Android/iOS/Web）      Flutter Web 管理后台
        │ HTTPS REST /api/**  +  WebSocket /ws?token=JWT
        ▼
Spring Boot 3 模块化单体（auth/user/friend/post/team/chat/notification/recommend/moderation/admin/file/ws + common/config）
        │ MyBatis-Plus            │ Spring Data Redis        │ FileStorageService
        ▼                         ▼                          ▼
     MySQL 8                   Redis 7                   本地磁盘 uploads/
```

### 4.2 技术栈

**后端**

| 项 | 选型 | 说明 |
|---|---|---|
| 语言/框架 | Java 17 + Spring Boot 3.x | Web、Bean Validation |
| 鉴权 | Spring Security + JWT（HS256）+ Redis 会话 | 无状态登录，登出/封禁即时失效 |
| ORM | **MyBatis-Plus** | 分页插件、字段自动填充 |
| 数据库迁移 | Flyway | SQL 脚本版本化，含种子数据（预设标签、管理员账号） |
| 主数据库 | MySQL 8（utf8mb4） | 业务数据主存储 |
| 缓存/状态 | Redis（本机 3.2.100 / 生产 Redis 7，仅用基础命令）+ Spring Data Redis（Lettuce） | 见 4.5 |
| 实时通信 | Spring WebSocket（原生 JSON 协议，非 STOMP） | 单端点 `/ws?token=JWT` |
| 文件上传 | 本地磁盘 `uploads/` + 静态映射 `/uploads/**` | `FileStorageService` 接口隔离，可切 OSS |
| 接口文档 | springdoc-openapi（Swagger UI） | 联调用 |
| 管理后台 | 独立 Flutter Web 工程（见 4.7） | 替代原 Thymeleaf 方案 |

**客户端**

| 项 | 选型 |
|---|---|
| 移动端 | Flutter 3.x（已交付 36 屏 UI 工程 `unilink-app-code/`） |
| 状态管理 | Riverpod（`flutter_riverpod`） |
| 网络 | dio（拦截器挂 JWT、统一错误处理、401 跳登录） |
| WebSocket | web_socket_channel |
| 本地存储 | flutter_secure_storage（token） |
| 图片选择 | image_picker |
| 图标 | flutter_svg（现有 UI 已用） |
| 管理后台 | Flutter Web（`unilink-admin-code/`，7 屏 UI 已交付） |

**工程**

- Monorepo：`unilink-app-code/`、`unilink-admin-code/`、`backend/`（待建）、`design/`、`docs/`、`verification/`、`docker-compose.yml`（待建）
- 本地依赖：本机 MySQL 8 服务（库 `unilink` / `unilink_test`）+ 本地 Redis（localhost:6379）；Docker 非必需，`docker-compose.yml` 仅作可选标准化环境/部署预留
- 部署预留：后端 Dockerfile + compose（backend + MySQL + Redis + Nginx）；管理后台 web 构建产物交由 Nginx 或后端静态资源托管

### 4.3 仓库结构

```
UniLink/
├── unilink-app-code/      # Flutter App（36 屏 UI 已完成；待接 API）
├── unilink-admin-code/    # Flutter Web 管理后台（7 屏 UI 已完成；待接 API）
├── backend/               # 待建：Spring Boot 模块化单体
│   └── src/main/java/com/unilink/
│       ├── common/  config/
│       ├── auth/  user/  friend/  post/  team/  chat/
│       ├── notification/  recommend/  moderation/  admin/  file/  ws/
│   └── src/main/resources/db/migration/   # Flyway SQL
├── design/                # HTML/CSS 设计稿 + handoff
├── docs/                  # IA、图表、本 spec
├── verification/          # UI 冒烟结果
├── VERIFICATION.md
└── docker-compose.yml     # 待建：MySQL 8 + Redis 7
```

### 4.4 后端模块划分

模块间只允许通过各自 Service 接口调用，不跨模块直接操作对方的表/Repository。

| 模块 | 职责 |
|---|---|
| `auth` | 注册、登录、JWT 签发、Redis 会话、登出、踢下线 |
| `user` | 资料、标签库、自定义标签、头像、新用户引导、修改密码/邮箱 |
| `friend` | 好友申请、好友关系、拉黑 |
| `post` | 动态、可见性、点赞、收藏、评论（二级） |
| `team` | 队伍、成员、入队申请审核、公告、点赞/收藏、解散 |
| `chat` | 会话、消息、未读、陌生人额度校验 |
| `notification` | 站内通知 14 类事件、未读数、已读 |
| `recommend` | 相似用户打分与推荐理由 |
| `moderation` | 举报、封禁联动 |
| `admin` | 管理后台统计与治理操作接口 |
| `file` | 图片上传、本地存储、访问 URL |
| `ws` | WebSocket 连接管理、心跳、消息推送、在线状态 |
| `common` / `config` | 统一响应、异常、分页、安全配置、限流、敏感词过滤 |

### 4.5 Redis 用途

1. **登录态/登出失效**：JWT 含会话 ID，Redis 存有效会话；登出、封禁时立即删除
2. **在线状态与 WS 连接映射**：`ws:online:{userId}`
3. **热点缓存**：推荐结果（按用户 5 分钟）、资料卡广场首屏、动态流首页
4. **防刷限流**：登录失败锁定、好友申请/发帖/评论频率
5. **并发控制**：加入队伍/审核通过时用分布式锁防止超员

### 4.6 WebSocket 协议（原生 JSON）

- 连接：`/ws?token=JWT`（握手校验 token + Redis 会话有效；多设备多连接均可推送）
- 心跳：客户端 30s 发 `PING`，服务端回 `PONG`；60s 无响应断开
- 断线重连：客户端指数退避重连，重连后按最后消息 ID 拉取增量（REST）

| 方向 | 消息 | 载荷 |
|---|---|---|
| C→S | `CHAT_SEND` | `{clientMsgId, conversationId, type: TEXT/IMAGE, content}` |
| C→S | `READ` | `{conversationId, lastReadMessageId}` |
| C→S | `PING` | — |
| S→C | `CHAT_ACK` | `{clientMsgId, messageId, createdAt}` |
| S→C | `CHAT_MSG` | `{message}`（推给会话在线成员） |
| S→C | `NOTIFY` | `{notification}` |
| S→C | `PONG` | — |
| S→C | `ERROR` | `{code, message}` |

发送校验顺序：会话有效 → 未封禁 → 是会话成员 → 权限（好友关系 / 陌生人额度 / 队伍成员）→ 内容校验 → 限流 → 落库（`UQ(sender_id, client_msg_id)` 幂等）→ 回执 + 推送。

### 4.7 管理后台方案（修订）

原计划为 Spring Boot + Thymeleaf 服务端页面；因 UI 阶段已交付独立 Flutter Web 工程 `unilink-admin-code/`（7 屏），**决定沿用该 Flutter 管理端**：

- 后端提供 `/api/admin/**` REST 接口，管理员账号 `role=ADMIN`，独立登录（JWT + Redis 会话）
- 管理后台的 API 客户端同样用 dio（独立轻量 service 层，状态管理按简单 ChangeNotifier/Provider 实现即可）
- 部署：`flutter build web` 产物放到 Nginx（与后端同域）或由 Spring Boot 静态资源目录托管

## 5. 数据模型

MySQL 8，23 张表，utf8mb4。完整字段与关系见 `docs/diagrams/er-diagram.drawio`。要点：

**用户与标签**
- `users`：id, username(UQ), password_hash, phone(UQ, 必填), email(可空), role(USER/ADMIN), status(ACTIVE/BANNED), onboarding_done, last_active_at, created_at, updated_at
- `user_profiles`：user_id(PK/FK), nickname, avatar_url, gender(MALE/FEMALE/UNKNOWN), birthday, school, major_or_job, city, bio, current_status, created_at, updated_at
- `tags`：id, name(UQ), category(兴趣/身份/目标), is_preset, created_by, created_at
- `user_tags`：user_id + tag_id (联合主键)

**好友与拉黑**
- `friend_requests`：id, from_user_id, to_user_id, message, status(PENDING/ACCEPTED/REJECTED/CANCELLED), created_at, handled_at；UQ(from_user_id, to_user_id)（被拒后原记录重新发起）
- `friendships`：id, user_a_id, user_b_id（约定 a<b）, created_at；UQ(user_a_id, user_b_id)
- `blocks`：blocker_id + blocked_id (联合主键), created_at

**队伍**
- `teams`：id, leader_id, title, description, cover_url, event_time, location, visibility(PUBLIC/PRIVATE), join_type(OPEN/APPROVAL/PASSWORD), join_question, password_hash, max_members(可空=不限), announcement, status(ACTIVE/DISSOLVED), like_count, favorite_count, created_at, updated_at
- `team_members`：id, team_id, user_id, role(LEADER/MEMBER), joined_at；UQ(team_id, user_id)
- `team_join_requests`：id, team_id, user_id, answer_text, status(PENDING/APPROVED/REJECTED/CANCELLED), created_at, handled_at
- `team_likes`：team_id + user_id (联合主键), created_at
- `team_favorites`：team_id + user_id (联合主键), created_at

**动态**
- `posts`：id, author_id, content, visibility(PUBLIC/FRIENDS/PARTIAL/PRIVATE), expires_at(可空=永久), like_count, comment_count, favorite_count, deleted, created_at, updated_at
- `post_images`：id, post_id, url, sort_order
- `post_visible_users`：post_id + user_id (联合主键)
- `post_likes` / `post_favorites`：post_id + user_id (联合主键), created_at
- `post_comments`：id, post_id, author_id, root_id(空=一级评论；二级回复指向一级评论 id), reply_to_user_id, content, deleted, created_at

**聊天**
- `conversations`：id, type(PRIVATE/TEAM), user_a_id, user_b_id, team_id, last_message_at, created_at
- `conversation_members`：conversation_id + user_id (联合主键), last_read_message_id, history_from_message_id(新成员可见历史的起始消息 id，私聊=0，群聊入队时=当前最新消息 id), stranger_msg_count, joined_at
- `messages`：id, conversation_id, sender_id, client_msg_id, type(TEXT/IMAGE), content, created_at；UQ(sender_id, client_msg_id)；索引(conversation_id, id)

**通知与治理**
- `notifications`：id, user_id(接收者), type, actor_id, target_type, target_id, content, is_read, created_at
- `reports`：id, reporter_id, target_type(USER/POST/COMMENT/TEAM), target_id, reason, description, status(PENDING/HANDLED/DISMISSED), handler_id, handle_action, handled_at, created_at；UQ(reporter_id, target_type, target_id)

## 6. 业务规则（定稿）

### 6.1 账号与资料

- 注册：username（4-20 位，字母/数字/下划线，唯一）、password（8-32 位，至少含字母和数字）、phone（11 位大陆手机号，唯一，必填）、email（格式校验、唯一、选填，设置页可补/改）。注册成功自动登录进入引导页。
- 引导：选 3~5 个兴趣标签 + 1 条当前状态（≤50 字）；未完成引导只能访问引导/设置/退出接口。
- 登录：同一账号失败 5 次锁 10 分钟（Redis 计数）；允许多设备同时在线（每设备一个会话）；登出只删当前会话。**首版不做密码找回**，登录后可在设置页修改密码（需旧密码）。
- 资料：昵称（1-20 字，可重名）、头像、性别（男/女/保密）、生日（选填，只展示年龄）、学校、专业/职业、城市、个性签名（≤100 字）、当前状态（≤50 字）。**手机号/邮箱永不对外展示**。
- 资料卡广场：头像/昵称/性别年龄/城市/学校或职业/前 3 个标签/当前状态；筛选：标签（多选=命中任一）、性别、年龄段、城市、学校/职业关键字；排除自己、封禁用户、拉黑双向；每页 20。
- 用户主页：资料卡 + TA 的动态（按 viewer 权限过滤）+ 加好友 / 私聊 / 举报 / 拉黑。

### 6.2 标签

- 预设标签三类：兴趣 / 身份 / 目标（如学生、职场人、求职、考研、找搭子、音乐、篮球、健身…），Flyway 种子数据。
- 自定义标签：2-10 字，同名自动复用；全局可搜可用；管理员可删除违规自定义标签。
- 每人 3~15 个标签；引导阶段至少 3 个。

### 6.3 好友

- 申请：验证语选填（≤100 字）；不能申请自己/已是好友/存在反向 PENDING/拉黑双向；每日 30 条上限；被拒后原记录可重新发起。
- 处理：同意 → 建好友关系 + 建私聊会话（若不存在）+ 通知申请方；拒绝 → 通知；申请方可撤回。
- 好友申请入口：通知中心 +「我的-好友-好友申请」列表。
- 好友列表显示在线状态点；好友上限 500。
- 删除好友：双向解除，静默不通知；私聊历史保留，恢复陌生人额度规则。
- 拉黑：入口在主页/聊天页/菜单/黑名单管理；效果：广场双向不可见（资料卡、动态流、评论、推荐、搜索）、解除好友、取消双方 PENDING、私聊不可发送、无法互相申请好友；**公开队伍/群聊内不做隔离**（已知边界）。

### 6.4 队伍

- 创建：标题 1-30 字必填；描述 ≤500、封面、活动时间、地点均选填；可见性（公开/私密）；加入方式（自由/答题审核/密码）；审核问题 ≤100 字；密码 6-20 位；人数上限 2-500 或不限（含队长）。创建者自动入队为队长。
- 卡片：封面/标题/人数(x/上限)/活动时间/地点/公开或私密标记/已结束标记；列表最新在前；「我的队伍」= 我创建的 + 我加入的。
- 可见性：公开队伍所有人可见；私密队伍仅队长及其**当前好友**可见可加入（列表/详情/搜索均过滤，无权访问 403）。已入队成员不因后续解除好友/拉黑被移出。
- 加入：自由直接进；密码校验后进；审核填答案（≤200 字）→ 队长审批（通过/拒绝均通知）→ 通过入队；申请人可撤回；被拒可再申请；已是成员/已有 PENDING 不可重复。
- 容量：Redis 锁 + 事务校验，满员拒绝；队长把上限改到小于现有成员数 → 拒绝。
- **过期规则**：`event_time` 已过 → 标记「已结束」，不可新加入/审批；**过期 3 天内仍展示，超过 3 天不再在公共列表/搜索中展示**（「我的队伍」保留展示，以便队长改期重开、成员回看群聊）；队长修改活动时间（改为未来）后恢复开放。
- 成员操作：队员可退出；队长不可退出（只能解散）；队长可移除成员（通知；被移者不可再拉群聊）、编辑队伍信息、发/改公告（≤500）、解散（通知全员，群聊变只读保留历史）。
- 点赞/收藏：可见即可点赞/收藏、可取消；`like_count/favorite_count` 冗余；通知队长（不通知自己）。
- 群聊：队员自动进群聊会话；**新成员不可见入队前的历史消息**（入队时已读位初始化为当前最新消息）；退出/被移出后不可收发和拉取。
- 队长被封禁：其名下 ACTIVE 队伍自动解散并通知成员。

### 6.5 动态

- 发布：文字 1-2000 字、图片 0-9 张，至少其一；可见性四选一（默认公开）；指定好友可见至少选 1 人；过期时间必须晚于当前时间，不设=永久；每日 50 条上限。
- 不支持编辑，可删除（逻辑删除，计数同步）。
- 可见性（按 viewer）：作者本人全可见；PUBLIC 且未过期 → 所有人；FRIENDS → 作者好友；PARTIAL → 名单内且当前仍是好友；PRIVATE → 仅作者；过期后仅作者可见；拉黑关系不可见。所有互动（点赞/收藏/评论）以可见性为前提。
- 广场动态流 = 对 viewer 可见的未过期帖子（时间倒序，带可见性标记）；自己的私密/过期动态在"我的动态"查看。
- 可点赞/收藏自己的动态（不通知自己）；收藏/点赞列表自动过滤已不可见/已删除内容。
- 评论：一级评论 ≤500 字；二级回复挂同一根评论下（记录 `reply_to_user_id`），≤500 字；一级评论通知作者，二级回复通知被回复者，自己触发不通知；评论作者可删自己的评论；动态作者可删自己动态下任意评论；一级评论删除后其下回复一并隐藏；每日评论 100 条上限。

### 6.6 聊天

- 会话类型：私聊（任意用户间，懒创建）、队伍群聊（随队伍创建）。
- **陌生人私聊限制**（非好友）：每方累计最多 3 条（合计 6 条）、单条 ≤30 字、仅文本、不可发图；额度按会话累计不重置（`conversation_members.stranger_msg_count`）；额度用尽输入禁用并引导加好友。
- **成为好友后**：不限条数（≤1000 字）、可发图片。解除好友后恢复陌生人限制（额度不重置）。
- 队伍群聊：成员可发文字（≤1000 字）/图片；非成员不可收发/拉取。
- 消息类型：TEXT、IMAGE（先 REST 上传得 URL）。不做撤回、删除、对方已读回执。
- 未读：`last_read_message_id` 之后他人消息数；进入聊天页/收到消息时调用已读上报。
- 在线状态：Redis；心跳 30s；多设备同时推送；断线重连拉增量。

### 6.7 推荐

- 打分：标签 Jaccard×100 + 同校 +20 / 同城 +10 / 同职业 +10 / 年龄差 ≤3 岁 +5（年龄未知不加分）。
- 过滤：自己、封禁、已是好友、PENDING（双向）、拉黑（双向）。
- 取前 20；Redis 缓存 5 分钟（资料/关系变更时失效）。
- 推荐理由：共同标签最多 2 个 → "你们都喜欢 A、B"；否则同校 → "你们都来自 X"；同城 → "你们都在 X 城"。
- 标签不足 3 个：推荐页提示完善资料。

### 6.8 搜索

- 搜索页三 Tab：用户 / 队伍 / 标签。
- 用户：按用户名、昵称、标签关键词搜索（排除封禁、拉黑双向）。
- 队伍：按标题搜索（私密队伍仅队长及好友可见）。
- 标签：搜索结果点击进入标签用户列表页（该标签下的用户卡片流）。

### 6.9 通知

- 14 类事件：FRIEND_REQUEST、FRIEND_ACCEPTED、FRIEND_REJECTED、TEAM_APPLY、TEAM_APPROVED、TEAM_REJECTED、TEAM_REMOVED、TEAM_DISSOLVED、POST_LIKE、POST_COMMENT、POST_REPLY、POST_FAVORITE、TEAM_LIKE、TEAM_FAVORITE。
- 在线走 WS `NOTIFY` 推送；离线进通知中心；点击通知跳对应页面并置已读；支持全部已读；消息 Tab 红点 = 聊天未读 + 通知未读。

### 6.10 举报与管理后台

- 举报对象：USER/POST/COMMENT/TEAM；原因预设（垃圾广告/色情低俗/人身攻击/诈骗/其他）+ 说明 ≤300 字；同一人同一对象只能举报一次。
- 管理后台页面：登录、概览统计、举报管理（驳回/删除内容/封禁用户/解散队伍）、用户管理（搜索/封禁/解封）、动态管理（下架）、队伍管理（解散）、标签管理（删自定义标签）。
- 封禁联动：踢下线（删 Redis 会话）+ 自动解散其创建的队伍 + 其资料/动态/评论在广场不可见。
- 种子管理员账号 `admin` / 初始密码由启动初始化器 `AdminInitializer`（委托 `UserService.seedAdminIfMissing`）在不存在 ADMIN 时创建，密码可由 `ADMIN_PASSWORD` 环境变量覆盖；已存在管理员时不覆盖旧密码并输出警告（文档提醒上线前修改）。

### 6.11 横切规则

- 限流（Redis 计数）：登录失败 5 次锁 10 分钟；好友申请 30/天；发帖 50/天；评论 100/天；同一秒 WS 消息频率限制。
- 图片：≤10MB/张，jpg/png/webp/gif，UUID 文件名（防目录遍历），单次上传 1 张（多图客户端多次上传）。
- 敏感词：可配置词库（resources 下 txt），校验昵称、标签、队伍标题/描述/公告、动态文字、评论、个性签名、当前状态。
- 时间：DB 存 UTC，接口 ISO-8601，客户端本地化展示。
- 密码 BCrypt；JWT HS256；越权统一 403/404 不泄露资源存在性。
- 统一响应 `{code, message, data}`；分页 `{list, total, page, pageSize}`。
- 默认头像/封面内置静态资源。

## 7. 接口约定（概览）

- 前缀 `/api`；认证：`Authorization: Bearer <JWT>`；管理员接口 `/api/admin/**` 要求 ADMIN 角色。
- 主要 REST 分组：
  - `/api/auth`：register、login、logout、me
  - `/api/users`：资料读改、标签库/自定义标签、onboarding、头像、修改密码、补填邮箱、用户主页、在线状态
  - `/api/plaza`：profiles（资料卡广场）、posts（动态流）
  - `/api/posts`：发布/删除/详情、like、favorite、comments、comments/{id}/replies
  - `/api/friends`：申请/处理/撤回/列表/删除；`/api/blocks` 拉黑名单
  - `/api/teams`：列表/搜索/我的、创建/编辑/详情、join、join-request（答题）、approve/reject、撤回、leave、移除成员、公告、解散、like、favorite
  - `/api/chat`：conversations、messages（beforeId 分页）、read
  - `/api/recommendations`：推荐列表（含理由）
  - `/api/search`：users / teams / tags
  - `/api/notifications`：列表、未读数、已读
  - `/api/reports`：提交举报
  - `/api/me`：my posts、liked posts/teams、favorite posts/teams
  - `/api/files/upload`：图片上传
  - `/api/admin/**`：overview、reports 处理、users 封禁/解封、posts 下架、teams 解散、tags 删除
- WebSocket `/ws?token=JWT`：见 4.6。

（详细请求/响应字段在实施计划与代码中定义，并由 Swagger 生成文档。）

## 8. 客户端实现

### 8.1 现有 UI 代码资产

- `unilink-app-code/`：36 屏 Flutter 静态 UI（主题"日光会客厅"亮/暗两套、公共组件、SVG 图标、字体），已有演示级交互，数据为页面内硬编码假数据；无状态管理库、无网络层；路由为 `MaterialApp.routes` 命名路由。
- `unilink-admin-code/`：7 屏 Flutter Web 静态 UI。

### 8.2 App 接入改造策略

1. **保留视觉层**：`theme.dart`、`widgets/`、各 `screens/` 布局与样式保持不动；路由沿用现有 `MaterialApp.routes` 命名路由（不迁移 go_router，减少改动量）。
2. **新增数据层**：
   - `lib/core/network/`（dio 单例、JWT 拦截器、错误映射、统一响应解析）
   - `lib/core/storage/`（flutter_secure_storage 封装 token/用户信息）
   - `lib/core/ws/`（WebSocket 连接、心跳、重连、事件流）
   - `lib/features/<模块>/data/`（model + repository 接口 + REST 实现）
3. **接入 Riverpod**：以 provider 管理登录态、用户资料、广场、动态、队伍、聊天、通知、推荐等数据；页面把硬编码假数据替换为 provider 数据。
4. **状态补齐**：按 IA 第 5 节实现每页的加载/空/错误/成功态；401 跳登录页。
5. **演示交互替换**：表单校验/Toast → 真实请求；陌生人额度、未读、WS 实时消息、图片上传逐一接入。
6. 启动路由按登录态分流：有效会话→广场；无→启动/登录；未完成引导→引导页。

### 8.3 管理后台接入

- `unilink-admin-code/` 新增轻量 API service（dio）对接 `/api/admin/**`，登录态存 secure storage，401 回登录页；各列表页/操作按钮替换演示数据为真实接口。

## 9. 安全与非功能

- 密码 BCrypt 存储；JWT HS256（过期 + 会话 ID）；Redis 会话表支持登出/封禁即时失效。
- 全部资源访问做归属与可见性校验；越权统一 403/404。
- 上传接口校验扩展名/MIME/大小，UUID 重命名，静态目录不可列出。
- 并发：加入队伍/审核通过用 Redis 分布式锁 `lock:team:{id}` + 数据库事务；消息幂等靠唯一约束。
- 限流与敏感词见 6.11。

## 10. 测试策略

- **后端**：
  - 单元测试（JUnit 5）：推荐打分与理由、动态可见性矩阵、队伍加入/过期/容量规则、陌生人消息额度、敏感词、封禁联动
  - 集成测试（MockMvc + 本机 MySQL 测试库 `unilink_test` + 本地 Redis，启动时 Flyway clean+migrate、测试前 flushDb）：认证、好友流程、队伍流程、动态流程、通知、管理后台接口
  - 冒烟：启动后核心接口脚本
- **前端**：`flutter analyze` 0 error；Riverpod notifier 单测 + 关键组件 widget 测试
- **端到端**：双账号手工冒烟（注册→广场→加好友→私聊→队伍→动态→通知→举报→后台处理）

## 11. 本地运行

```powershell
# 1. 基础设施：确认本机 MySQL 8 服务（MySQL80）与本地 Redis（C:\Redis-x64-3.2.100）在运行
#    （无需 Docker；docker-compose.yml 仅作可选标准化环境）

# 2. 后端（Flyway 自动建表 + 种子数据）
cd backend && ./mvnw.cmd spring-boot:run     # http://localhost:8080, Swagger: /swagger-ui.html

# 3. Flutter App（本机 SDK 位于 C:\Flutter\flutter\bin）
C:\Flutter\flutter\bin\flutter.bat run -d chrome   # 或 android / web-server
# Android 模拟器 API base 用 10.0.2.2:8080；桌面/Web 用 localhost:8080
```

部署预留：`backend/Dockerfile` + compose（backend + MySQL + Redis + Nginx）+ 管理后台 `flutter build web` 产物。

## 12. 实施阶段（Milestones）

| # | 里程碑 | 内容 |
|---|---|---|
| M1 | 工程与基础设施 | `backend/` 骨架、docker-compose、Flyway V1 全表结构、common/config/security/统一响应/异常/Swagger、种子数据 |
| M2 | 账号与资料 | auth（注册/登录/登出/会话）、user（资料/标签/引导/密码/邮箱）、file 上传 |
| M3 | 广场与动态 | 资料卡广场筛选、用户主页、动态 CRUD/可见性/点赞/收藏/评论/我的动态/我的点赞/我的收藏 |
| M4 | 好友与拉黑 | 申请/同意/拒绝/撤回/列表/删除、拉黑与效果 |
| M5 | 队伍 | 创建/编辑/列表/详情/搜索、三种加入方式、审批、成员管理、公告、解散、点赞/收藏、过期规则、我的队伍 |
| M6 | 聊天与通知 | 会话/消息 REST、陌生人额度、WebSocket 通道、未读、通知中心 14 类事件 |
| M7 | 推荐与搜索 | 推荐打分与理由、缓存；搜索用户/队伍/标签 |
| M8 | 举报与管理后台 API | 举报、管理后台统计与治理操作、封禁联动、标签管理 |
| M9 | Flutter App 接入 | core（dio/存储/WS）+ Riverpod + 各模块 repository，逐屏替换 mock，状态补齐 |
| M10 | 管理后台接入与联调 | admin API 接入、双账号端到端冒烟、测试补齐、修 bug |

## 13. v1 非目标与已知边界

- 不做：密码找回、动态编辑、消息撤回/删除/已读回执、系统级推送（APNs/厂商通道）、队长转让、账号注销、关注/粉丝、评论点赞。
- 已知边界：拉黑不隔离公开队伍/群聊内的共存；管理后台沿用 Flutter Web 工程而非 Thymeleaf。
- Flutter 路由暂保留现有命名路由，不迁移 go_router。
