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

统一响应：`{code, message, data}`；错误码见 `ErrorCode` 枚举。
