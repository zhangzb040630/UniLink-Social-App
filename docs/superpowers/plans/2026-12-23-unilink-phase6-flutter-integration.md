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
- [ ] **Task 6.8（管理后台）**：`unilink-admin-code/` 接入 `dio`、`shared_preferences`、`AdminApi`、`AdminStore` 及全部 7 屏真实 API（登录校验 `role=ADMIN`、概览、举报处理按 `targetType` 过滤动作、用户封禁/解封、动态下架、队伍解散、自定义标签删除），补充 `admin_api_test.dart`。
- [ ] **Task 6.1（App core）**：`unilink-app-code/lib/core/` 搭建 `app_config.dart`、`api_exception.dart`、`page_result.dart`、`token_storage.dart`、`app_navigator.dart`、`api_client.dart`、`providers.dart`、`format_utils.dart`，补充 `api_client_test.dart`。
- [ ] **Task 6.2（App auth）**：`lib/features/auth/` 搭建模型、仓库与 Riverpod `SessionController`，接入 `splash`、`login`、`register`、`onboarding` 与 `settings` 退出登录。

### Phase 6B — App 业务模块接入（待 Phase 6A 完成后推进）
- [ ] **Task 6.3**：我的/编辑资料/头像上传/设置（补填邮箱）/修改密码/我的动态/我的点赞/我的收藏/黑名单
- [ ] **Task 6.4**：资料卡广场/动态流/用户主页/动态详情/发布/搜索三 Tab/标签用户/推荐
- [ ] **Task 6.5**：好友列表/好友申请/加好友/删除好友/拉黑/举报提交
- [ ] **Task 6.6**：队伍列表/搜索/我的队伍/创建编辑/详情/加入三方式/审批/公告/解散/点赞收藏

### Phase 6C — App 实时通信与端到端收尾（待 Phase 6B 完成后推进）
- [ ] **Task 6.7**：WebSocket 客户端、私聊/群聊、陌生人额度、会话列表、通知列表与实时角标
- [ ] **Task 6.9**：双账号 + 管理员 9 条端到端冒烟清单与全局假数据清理
