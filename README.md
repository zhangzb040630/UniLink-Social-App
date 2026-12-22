# UniLink · 日光会客厅

面向全年龄段的陌生人交友社交 App。采用公共“广场/操场”模式：用户通过资料卡广场、动态流、推荐与队伍活动发现同频的人，无需预先知道联系方式即可建立联系。

## 仓库结构

```text
UniLink - Social App/
├── unilink-app-code/      # Flutter App（36 屏 UI 已完成，待接入后端 API）
├── unilink-admin-code/    # Flutter Web 管理后台（7 屏 UI 已完成，待接入后端 API）
├── backend/               # Spring Boot 3 模块化单体后端（待 Phase 1 创建）
├── design/                # HTML/CSS 设计稿与 handoff 交接资源
├── docs/                  # 产品 Spec、信息架构、draw.io 图表与实施计划
├── verification/          # Flutter 路由冷启动冒烟原始结果
├── AGENTS.md              # 仓库级开发规范与协作约束（必读）
├── VERIFICATION.md        # UI 视觉优化与回归验证记录
└── docker-compose.yml     # 可选标准化环境（MySQL 8 + Redis 7）；本地也可直接用本机 MySQL/Redis
```

## 核心文档

- 开发规范与约束：[AGENTS.md](AGENTS.md)
- 产品与技术设计文档（Spec）：[docs/superpowers/specs/2026-12-18-unilink-design.md](docs/superpowers/specs/2026-12-18-unilink-design.md)
- 信息架构（IA）：[docs/design/information-architecture.md](docs/design/information-architecture.md)
- 总实施计划（Phase 1–6）：[docs/superpowers/plans/2026-12-18-unilink-master-plan.md](docs/superpowers/plans/2026-12-18-unilink-master-plan.md)
- Phase 1 执行级计划：[docs/superpowers/plans/2026-12-18-unilink-phase1-backend-foundation-auth.md](docs/superpowers/plans/2026-12-18-unilink-phase1-backend-foundation-auth.md)
- UI 验收记录：[VERIFICATION.md](VERIFICATION.md)

## 本地运行

### 1. Flutter App 预览（36 屏）

```powershell
cd "unilink-app-code"
C:\Flutter\flutter\bin\flutter.bat pub get
C:\Flutter\flutter\bin\flutter.bat run -d web-server --web-hostname 127.0.0.1 --web-port 7357 --no-web-resources-cdn
# 访问 http://127.0.0.1:7357/#/plaza
```

### 2. Flutter Web 管理后台预览（7 屏）

```powershell
cd "unilink-admin-code"
C:\Flutter\flutter\bin\flutter.bat pub get
C:\Flutter\flutter\bin\flutter.bat run -d web-server --web-hostname 127.0.0.1 --web-port 7357 --no-web-resources-cdn
# 访问 http://127.0.0.1:7357/#/
```

> App 与管理后台默认共用 7357 端口，切换预览时请先停止前一个进程（或指定其他 `--web-port`）。

### 3. 后端与基础设施（Phase 1 搭建后可用）

> 本机未安装 Docker，Docker 非必需：本地开发直接使用本机 MySQL 8 服务（库 `unilink` / `unilink_test`，账号 `unilink` / `unilink123`）与本地 Redis（`C:\Redis-x64-3.2.100`，未启动时在该目录运行 `redis-server.exe redis.windows.conf`）。`docker-compose.yml` 仅作为可选标准化环境/部署预留。

```powershell
# 启动 Spring Boot 后端（默认 http://localhost:8080，Swagger: /swagger-ui.html）
cd backend
.\mvnw.cmd spring-boot:run
```

## 当前进度

- ✅ 产品设计文档、信息架构、4 张架构/ER/流程图、Phase 1–6 实施计划
- ✅ App（36 屏）与管理后台（7 屏）Flutter 静态 UI、视觉优化与冷启动冒烟回归
- ⏳ 后端基础设施与业务模块（Phase 1–5）、客户端接口联调（Phase 6）
