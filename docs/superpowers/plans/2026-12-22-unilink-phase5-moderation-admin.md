# Phase 5 实施计划 — 举报与管理后台 API（M8）

> 对齐 [Master Plan §6](2026-12-18-unilink-master-plan.md) 与 [设计规格书](../specs/2026-12-18-unilink-design.md)。

## 1. 工程与安全约束

- **模块边界**：`moderation` 与 `admin` 模块严禁直接导入或注入其他模块的 `mapper` 或 `entity`；跨模块读写统一经由目标模块 `service` 与 `dto`。
- **UTC 时区**：Java 统一使用 `LocalDateTime.now(ZoneOffset.UTC)` / `LocalDate.now(ZoneOffset.UTC)`；SQL 统一使用 `UTC_TIMESTAMP()`，禁止 `NOW()`。
- **防探测语义**：举报不可见/无权查看目标统一返回 404，不泄露资源存在性；权限不足（如非管理员访问 `/api/admin/**`、尝试封禁管理员）返回 403。
- **MyBatis XML**：全部放置于 `backend/src/main/resources/com/unilink/<module>/mapper/`。

## 2. 新增错误码

| 枚举 | 错误码 | HTTP | 默认消息 |
| --- | --- | --- | --- |
| `REPORT_NOT_FOUND` | 40410 | 404 | 举报记录不存在 |
| `ALREADY_REPORTED` | 60001 | 409 | 你已举报过该内容 |
| `REPORT_NOT_PENDING` | 60002 | 409 | 该举报已被处理 |
| `CANNOT_BAN_ADMIN` | 60003 | 403 | 不能封禁管理员账号 |

## 3. 任务分解

### Task 5.1 — 举报提交（`com.unilink.moderation`）
- `POST /api/reports`：`{targetType: USER|POST|COMMENT|TEAM, targetId, reason: SPAM|ADULT|ABUSE|FRAUD|OTHER, description?}`
- 补充说明去空白后为空置 `null`，长度 ≤ 300。
- 目标可见性校验（不可见统一 404）：
  - `USER`：不可举报自己（400）；目标需为 `ACTIVE` 且 `role=USER` 且非双向拉黑（否则 404）。
  - `POST`：复用 `PostAccessService.requireVisiblePost`（404 `POST_INVISIBLE`）。
  - `COMMENT`：评论未删除、所属动态可见、评论作者及父评论（若存在）均可见且非双向拉黑（否则 404 `COMMENT_NOT_FOUND`）。
  - `TEAM`：队伍 `ACTIVE`、队长 `ACTIVE`，若为 `PRIVATE` 需为队长/成员/队长好友（否则 404 `TEAM_NOT_FOUND`）。
- 唯一约束 `(reporter_id, target_type, target_id)` 冲突 → 409 `ALREADY_REPORTED(60001)`。

### Task 5.2 — 封禁联动与举报处理（`ModerationService`）
- `banUser(adminId, userId)`：校验存在且非管理员（`CANNOT_BAN_ADMIN`）→ 更新 `users.status='BANNED'` → 解散其担任队长的全部 `ACTIVE` 队伍并发送 `TEAM_DISSOLVED` 通知 → `sessionService.revokeAll(userId)` → `wsSessionRegistry.disconnectUser(userId)` → 失效动态流与推荐缓存。
- `unbanUser(adminId, userId)`：恢复 `ACTIVE` 并失效相关缓存。
- `handleReport(adminId, reportId, action)`（事务 + `WHERE id=? AND status='PENDING'` 条件更新）：
  - 合法动作矩阵：
    - `USER`：`DISMISS`、`BAN_USER`、`DELETE_CONTENT`（映射为封禁）
    - `POST`：`DISMISS`、`DELETE_CONTENT`、`BAN_USER`（封禁作者）
    - `COMMENT`：`DISMISS`、`DELETE_CONTENT`（含一级删二级与 `comment_count` 精准扣减）、`BAN_USER`（封禁作者）
    - `TEAM`：`DISMISS`、`DISSOLVE_TEAM`、`DELETE_CONTENT`（映射为解散）、`BAN_USER`（封禁队长并联动解散队伍）
  - 非法组合返回 400；已处理举报返回 409 `REPORT_NOT_PENDING(60002)`。

### Task 5.3 — 管理后台 API（`com.unilink.admin`，`ROLE_ADMIN`）

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/admin/overview` | `{userCount, postCount, teamCount, pendingReportCount}` |
| GET | `/api/admin/reports?status=&targetType=&page=&pageSize=` | 举报列表（含对象摘要/作者/举报人/时间） |
| POST | `/api/admin/reports/{id}/handle` | body `{action}` |
| GET | `/api/admin/users?keyword=&status=&page=&pageSize=` | 用户列表（含手机号、邮箱、状态） |
| POST | `/api/admin/users/{id}/ban` | 封禁用户及联动处置 |
| POST | `/api/admin/users/{id}/unban` | 解封用户 |
| GET | `/api/admin/posts?keyword=&deleted=&page=&pageSize=` | 动态列表（默认含已删除） |
| DELETE | `/api/admin/posts/{id}` | 下架动态（逻辑删除） |
| GET | `/api/admin/teams?keyword=&status=&page=&pageSize=` | 队伍列表 |
| POST | `/api/admin/teams/{id}/dissolve` | 解散队伍并通知成员 |
| GET | `/api/admin/tags?onlyCustom=true&keyword=&page=&pageSize=` | 标签列表（默认仅自定义，含创建者与使用人数） |
| DELETE | `/api/admin/tags/{id}` | 删除自定义标签（预设 → 400，级联删 `user_tags`） |

## 4. 验收清单

- [x] 新增错误码与 `POST /api/reports` 举报提交及可见性校验完成
- [x] `ModerationService` 封禁联动、举报处理矩阵与跨模块管理服务完成
- [x] `AdminController` 全部 12 个管理后台接口完成
- [x] `ReportAdminIT` 覆盖防重、防探测、越权 403、四种动作、封禁联动、解封、下架、解散与标签级联删除
- [x] `.\mvnw.cmd test` 全量通过（90/90）；无 `NOW()` 与跨模块 `mapper`/`entity` 违规引用
- [x] 同步更新 Master Plan 与 `backend/README.md`
