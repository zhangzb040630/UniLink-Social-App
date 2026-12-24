# Phase 6 实施计划 — Flutter App 与管理后台接入（M9 + M10）

> 对齐 [Master Plan §7](2026-12-18-unilink-master-plan.md) 与 [AGENTS.md](../../../AGENTS.md)。

## 1. 硬约束

- `unilink-app-code/` 与 `unilink-admin-code/` 保持独立 Flutter 工程，互不覆盖。
- 保留现有「日光会客厅」视觉层与 `MaterialApp.routes` 命名路由（`Navigator.pushNamed`），不迁移 `go_router`。
- 不修改 `design/` 目录。
- Flutter SDK：`C:\Flutter\flutter\bin\flutter.bat`。
- 门禁：`flutter analyze` 0 error，`flutter test` 全通过。

## 2. 分波次任务分解

### Phase 6A — 管理后台全量接入 + App 基座与认证引导
- [x] **Task 6.8（管理后台）**：`unilink-admin-code/` 接入 `dio`、`shared_preferences`、`AdminApi`、`AdminStore` 及全部 7 屏真实 API（登录校验 `role=ADMIN`、概览、举报处理按 `targetType` 过滤动作、用户封禁/解封、动态下架、队伍解散、自定义标签删除），补充 `admin_api_test.dart`。
- [x] **Task 6.1（App core）**：`unilink-app-code/lib/core/` 搭建 `app_config.dart`、`api_exception.dart`、`page_result.dart`、`token_storage.dart`、`app_navigator.dart`、`api_client.dart`、`providers.dart`、`format_utils.dart`，补充 `api_client_test.dart`。
- [x] **Task 6.2（App auth）**：`lib/features/auth/` 搭建模型、仓库与 Riverpod `SessionController`，接入 `splash`、`login`、`register`、`onboarding` 与 `settings` 退出登录。

### Phase 6B — App 业务模块接入（推进中）
- [x] **Task 6.3**：我的/编辑资料/头像上传/设置（补填邮箱）/修改密码/我的动态/我的点赞/我的收藏/黑名单
- [x] **Task 6.4**：资料卡广场/动态流/用户主页/动态详情/发布/搜索三 Tab/标签用户/推荐
- [x] **Task 6.5**：好友列表/好友申请/好友选择器/加好友/删除好友/拉黑/举报提交
- [x] **Task 6.6**：队伍列表/搜索/我的队伍/创建编辑/详情/加入三方式/审批/公告/解散/点赞收藏

### Phase 6C — App 实时通信与端到端收尾
- [x] **Task 6.7**：WebSocket 客户端、私聊/群聊、陌生人额度、会话列表、通知列表与实时角标
- [x] **Task 6.9**：双账号 + 管理员 9 条端到端冒烟清单与全局假数据清理

## 3. Task 6.9 收尾验证与修复记录（2026-12-24）

- **真实缺陷修复**：
  - `ApiClient.uploadFile`（`unilink-app-code/lib/core/network/api_client.dart`）：新增图片文件头魔数（PNG/JPEG/GIF/WEBP）与扩展名识别，规范不匹配扩展名并显式传入 `DioMediaType` `contentType`，修复后端 `LocalFileStorageService` 校验拒绝 `application/octet-stream` 的问题；补充 `api_client_test.dart` 单测。
  - `RecommendItemModel.fromJson`（`unilink-app-code/lib/features/user/models/user_models.dart`）：后端 `RecommendItem` 返回单字段字符串 `reason`，前端此前仅解析数组 `reasons` 导致推荐理由为空；已兼容 `reason` 字符串与 `reasons` 数组，并同步更新 `models_test.dart`。
- **静态遗留清理**：
  - 移除 `post_card.dart` 中 0 引用的 `ArtPanel` 与 `FeedPostCard`（保留 `StickyCard`、`PostMediaGrid`、`PostFeedCard`）。
  - 移除 `common.dart` 中 0 引用的 `goOrToast` 与 `showFriendRequestSheet` 遗留 `onSubmit == null` 假 toast 分支（`onSubmit` 改为 `required`）。
  - 将 `collection_widgets.dart` 中 `SavedPostCard.source` 默认值由 `'2 小时前 · 动态'` 改为 `''`。
- **可复现 live E2E 冒烟脚本（默认跳过，传 `--dart-define=RUN_LIVE_E2E=true` 执行）**：
  - `unilink-app-code/test/live_e2e_smoke_test.dart`（Stage 1 `part1` / Stage 3 `part3`）与 `unilink-admin-code/test/live_admin_e2e_smoke_test.dart`（Stage 2 `part2`）。
  - 针对本地运行中 Spring Boot（8080）+ MySQL + Redis + `/ws` 全链路实测清单 1–8，全部通过（Stage 1 PASS 4s、Stage 2 PASS、Stage 3 PASS）。
- **质量门禁与审计（清单 9）**：
  - 后端 `.\mvnw.cmd test`：**90/90 通过**（`BUILD SUCCESS`）。
  - App：`flutter analyze` **0 error / 0 warning**（仅 SDK `material.dart` 与既有 `info`），`flutter test` **12/12 通过**（+2 默认跳过 live E2E）。
  - 管理后台：`flutter analyze` **0 error / 0 warning**（仅 11 个 SDK `material.dart` `info`），`flutter test` **4/4 通过**（+1 默认跳过 live E2E）。
  - 全局审计：`FeedPostCard`/`ArtPanel`/`goOrToast`、后端 SQL `\bNOW\s*\(`、残留假数据关键词（`2 小时前 · 动态`、`假数据`、`演示数据`、`mock`）均 0 命中。
