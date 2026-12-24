# UniLink 开发规范与协作约束

本文档是面向开发者与 AI 助手的仓库级硬约束入口。详细业务规则与接口设计以原有文档为准，本文不重复抄写：

- 产品与业务规格：[docs/superpowers/specs/2026-12-18-unilink-design.md](docs/superpowers/specs/2026-12-18-unilink-design.md)
- 信息架构与页面状态：[docs/design/information-architecture.md](docs/design/information-architecture.md)
- 总实施计划与工程约定：[docs/superpowers/plans/2026-12-18-unilink-master-plan.md](docs/superpowers/plans/2026-12-18-unilink-master-plan.md)
- 架构与数据库图表：`docs/diagrams/*.drawio`
- 视觉交接规范：`design/unilink-app/handoff/HANDOFF.md`、`design/unilink-admin/handoff/HANDOFF.md`
- 项目交接说明：新会话开发前先阅读 [交接说明.md](交接说明.md)

---

## 1. Git 提交规范（强制）

- **提交注释必须使用中文**，采用 Conventional Commits 前缀格式：`<type>(<scope>): <中文描述>`。
  - 示例：`feat(backend-auth): 实现注册、登录与登录失败锁定`
  - 示例：`docs(spec): 修正通知类型数量与过期规则说明`
  - 常用 `type`：`feat`、`fix`、`docs`、`design`、`refactor`、`test`、`chore`
- 只暂存与当前任务明确相关的文件，禁止提交 `target/`、`uploads/`、`.dart_tool/`、`build/`、`.idea/`、`*.iml`、`local.properties`、`*.drawio.bkp`。
- 每个实施任务至少一次独立提交；禁止在未获用户明确确认前对远端执行 force push。

## 2. 后端约定（`backend/`，待 Phase 1 创建）

- **技术栈**：Java 17 + Spring Boot 3.3.x + MyBatis-Plus + Flyway（MySQL 8）+ Redis 7 + Spring Security / JWT（HS256）+ 原生 WebSocket `/ws`（非 STOMP）+ springdoc-openapi。
- **模块边界**：按 `auth / user / friend / post / team / chat / notification / recommend / moderation / admin / file / ws` 分包；模块内固定 `controller / service / dto / entity / mapper`；**跨模块只允许调用对方的 `service` 接口**，不得直接读写其他模块的表或 Mapper。
- **统一响应与错误码**：
  - 成功：`{ "code": 0, "message": "ok", "data": ... }`
  - 失败：HTTP 状态码与 `ErrorCode` 枚举一一对应，`message` 返回可直接展示的中文提示
  - 分页：`{ "list": [...], "total": n, "page": p, "pageSize": s }`（默认 `page=1, pageSize=20`，最大 50）
  - 错误码分段遵循 Master Plan §2.2
- **时间与时区（强制 UTC）**：
  - Java 统一使用 `LocalDateTime.now(ZoneOffset.UTC)`
  - JDBC URL 必须包含 `connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true`
  - SQL 中统一使用 `UTC_TIMESTAMP()` 或 Java 传入 UTC 参数，**禁止使用 `NOW()`**
- **安全与权限**：
  - 越权/不可见资源统一返回 404 语义，不泄露资源存在性；明确权限不足才返回 403
  - `OnboardingGateFilter` 对未完成引导用户采用**精确路径白名单**（不得直接放行 `/api/tags` 前缀，防止越权访问 `/api/tags/{id}/users`）
  - WebSocket 握手同时校验 JWT、Redis 会话、用户 `ACTIVE` 状态与 `onboarding_done=1`
  - 文件上传同时校验场景、大小（≤10MB）、扩展名（兼容 `.jpg/.jpeg`）、Content-Type 与文件头魔数，UUID 重命名落盘
  - 密钥与管理员默认密码在配置中保留 `${ENV:default}` 环境变量覆盖方式
- **并发与幂等**：
  - 加入队伍 / 审批通过必须使用 Redis 分布式锁 `lock:team:{id}` + 数据库事务（锁异常直接报错，不放行）
  - 聊天消息靠 `UQ(sender_id, client_msg_id)` 保证幂等
  - 一级/二级评论删除必须使用 `WHERE deleted = 0` 条件更新，并按实际受影响行数扣减 `comment_count`

## 3. 客户端约定（`unilink-app-code/` 与 `unilink-admin-code/`）

- 两个工程为**独立 Flutter 子项目**，互不覆盖。
- **保留现有视觉层与命名路由**：`theme.dart`、`widgets/`、`screens/` 的视觉结构与 `MaterialApp.routes`（`Navigator.pushNamed`）保持沿用，**不迁移 `go_router`**。
- **管理后台**：沿用 Flutter Web 工程 `unilink-admin-code/`，**不实现 Thymeleaf 页面**。
- **App 状态与网络（Phase 6）**：新增 `lib/core/`（`dio`、安全存储、WebSocket 客户端）与 `lib/features/<模块>/`（model + repository + Riverpod providers），保留亮/暗「日光会客厅」主题。
- **不要随意修改 `design/` 目录**下的原始 HTML/CSS/JS 设计稿。

## 4. 环境与编码约定

- **编码与换行**：所有文本文件统一使用 UTF-8（无 BOM）和 LF 换行（见 `.editorconfig` 与 `.gitattributes`）。
- **Flutter SDK**：本机位于 `C:\Flutter\flutter\bin\flutter.bat`（未加入 PATH 时请使用绝对路径）。
- **本地基础设施**：本机 MySQL 8 服务（3306；库 `unilink` / `unilink_test`，账号 `unilink` / `unilink123`，root 密码 `123456`）与本地 Redis（`C:\Redis-x64-3.2.100`，6379，未启动时在该目录运行 `redis-server.exe redis.windows.conf`）；Docker 非必需，`docker-compose.yml` 仅作可选标准化环境/部署预留。集成测试使用 `unilink_test` 库 + 本地 Redis（Flyway clean+migrate、测试前 flushDb）。
- **Shell**：Windows PowerShell 5.1 不支持 `&&` / `||`；执行 Maven Wrapper 使用 `.\mvnw.cmd`（PowerShell）或 `./mvnw.cmd`（Git Bash）。
- **质量门禁**：
  - 后端：对应任务单元/集成测试（`mvnw.cmd test`）全部通过，接口符合 Swagger 与统一响应约定
  - 前端：`flutter analyze` 0 error，`flutter test` 通过
  - 涉及文档/规则变更时，同步核对 Spec、IA、Master Plan 之间的一致性（例如 14 类通知、接口 HTTP 方法等）
