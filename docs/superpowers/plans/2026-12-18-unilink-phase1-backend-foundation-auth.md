# Phase 1 — 后端基础设施 + 账号与资料 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 从零搭建 `backend/`（Spring Boot 3 + MyBatis-Plus + MySQL 8 + Redis），完成 M1（工程框架、Flyway 全量 23 表、安全/会话/统一响应、Swagger）与 M2（注册/登录/引导/资料/标签/头像/上传/敏感词）全部接口并通过集成测试。

**Architecture:** 单模块 Spring Boot 应用，按业务分包（`auth`/`user`/`file` + `common`/`config`/`security`）；JWT（HS256）+ Redis 会话表；Flyway 管理表结构与种子数据；集成测试连接本机 MySQL 测试库（`unilink_test`）与本地 Redis（测试上下文启动时 Flyway clean+migrate，每条测试前 flushDb）。

**Tech Stack:** Java 17+（本机 JDK 21 可编译 Java 17 目标）、Spring Boot 3.3.5、Spring Security、jjwt 0.12.6、MyBatis-Plus 3.5.7、Flyway、MySQL 8（本机 MySQL80 服务）、Redis（本机 Redis 3.2.100，仅用基础命令）、springdoc-openapi 2.6.0、Lombok、JUnit 5、MockMvc。

**依据：** `docs/superpowers/specs/2026-12-18-unilink-design.md`（§4 技术架构、§5 数据模型、§6.1–6.2、§6.11）；`docs/superpowers/plans/2026-12-18-unilink-master-plan.md`（§2 通用约定、§0 环境）。

---

## 前置检查（开始前逐条确认）

```bash
java -version            # 期望 17+（本机 21）
mvn -v                   # 期望 3.9+（用于生成 Maven Wrapper）
"/c/Program Files/MySQL/MySQL Server 8.0/bin/mysql.exe" -uroot -p123456 -e "SELECT VERSION();"   # 期望 8.0.x
/c/Redis-x64-3.2.100/redis-cli.exe ping                                                          # 期望 PONG
```

所有命令在仓库根目录 `C:\Users\zhangzhl7\Desktop\UniLink - Social App` 的 Git Bash 中执行（下文路径相对仓库根）。

> **本机环境说明**：本机未安装 Docker，**不强制安装**——本地开发直接使用本机 MySQL 8 服务（`unilink` / `unilink_test` 库，账号 `unilink` / `unilink123`）与本地 Redis（`C:\Redis-x64-3.2.100`，未启动时在该目录运行 `redis-server.exe redis.windows.conf`）。`docker-compose.yml` 仍会创建，仅作为后续部署/他人标准环境的可选文件，本机不执行 `docker compose`。

## 任务总览（12 个任务，按顺序执行）

| # | 任务 | 产出 | 提交信息前缀 |
|---|---|---|---|
| 1 | 仓库基础设施 | `docker-compose.yml`、`backend/.gitignore` | `chore(infra):` |
| 2 | Spring Boot 工程骨架 | `backend/pom.xml`、配置、启动类、敏感词库、Maven Wrapper | `chore(backend):` |
| 3 | Flyway 全量 schema + 种子标签 | V1/V2 SQL、`AbstractIntegrationTest`、`FlywaySchemaIT` | `feat(db):` |
| 4 | common 公共层 + MyBatis-Plus 配置 | `ApiResponse`/`PageResult`/`ErrorCode`/`BusinessException`/`GlobalExceptionHandler`/`PageUtils`/`MybatisPlusConfig` + 单测 | `feat(common):` |
| 5 | 用户域实体与 Mapper | `User`/`UserProfile`/`Tag`/`UserTag` + 4 个 Mapper + `UserMapperIT` | `feat(user):` |
| 6 | 安全基础 | `JwtService`/`SessionService`/`AuthUser`/`JwtAuthFilter`/`RestAuthHandlers`/`SecurityConfig` + `JwtServiceTest`/`SecurityIT` | `feat(security):` |
| 7 | auth + UserService.getMe | 注册/登录/登出/me、`/api/users/me`、`AuthFlowIT`（含失败锁定、封禁） | `feat(auth):` |
| 8 | 敏感词过滤 | `SensitiveWordFilter` + `SensitiveWordFilterTest` | `feat(common):` |
| 9 | 引导门禁 | `OnboardingGateFilter` + 接入 SecurityConfig + `OnboardingGateIT` | `feat(security):` |
| 10 | 用户资料/标签/引导/密码/邮箱 API | `UserController`、`TagController`、`TagService`、扩展 `UserService` + `UserFlowIT` | `feat(user):` |
| 11 | 文件上传 + 头像 + 静态映射 | `FileStorageService`/`LocalFileStorageService`/`FileController`/`WebConfig` + `FileUploadIT` | `feat(file):` |
| 12 | 管理员种子 + Swagger + README + 冒烟 | `AdminInitializer`、`OpenApiConfig`、`backend/README.md`、手工冒烟 | `chore(backend):` |

最终文件树（Phase 1 完成后）：

```
backend/
├── .gitignore  pom.xml  mvnw  mvnw.cmd  .mvn/  README.md
└── src/
    ├── main/java/com/unilink/
    │   ├── UniLinkApplication.java
    │   ├── common/api/{ApiResponse,PageResult,PageUtils}.java
    │   ├── common/error/{ErrorCode,BusinessException,GlobalExceptionHandler}.java
    │   ├── common/sensitive/SensitiveWordFilter.java
    │   ├── config/{MybatisPlusConfig,WebConfig,OpenApiConfig,AdminInitializer}.java
    │   ├── security/{AuthUser,JwtService,SessionService,JwtAuthFilter,OnboardingGateFilter,RestAuthHandlers,SecurityConfig}.java
    │   ├── auth/controller/AuthController.java
    │   ├── auth/service/AuthService.java
    │   ├── auth/dto/{RegisterRequest,LoginRequest,AuthResponse}.java
    │   ├── user/entity/{User,UserProfile,Tag,UserTag}.java
    │   ├── user/mapper/{UserMapper,UserProfileMapper,TagMapper,UserTagMapper}.java
    │   ├── user/service/{UserService,TagService}.java
    │   ├── user/controller/{UserController,TagController}.java
    │   ├── user/dto/{MeResponse,TagDto,UpdateProfileRequest,UpdateTagsRequest,OnboardingRequest,ChangePasswordRequest,UpdateEmailRequest,CreateTagRequest}.java
    │   └── file/{FileStorageService,LocalFileStorageService,FileController}.java
    ├── main/resources/{application.yml,sensitive-words.txt,db/migration/V1__init_schema.sql,db/migration/V2__seed_tags.sql}
    ├── test/resources/application-test.yml
    └── test/java/com/unilink/
        ├── AbstractIntegrationTest.java
        ├── migration/FlywaySchemaIT.java
        ├── common/error/GlobalExceptionHandlerTest.java
        ├── common/sensitive/SensitiveWordFilterTest.java
        ├── security/{JwtServiceTest,SecurityIT,SessionServiceIT}.java
        ├── auth/AuthFlowIT.java
        ├── security/OnboardingGateIT.java
        ├── user/UserMapperIT.java
        ├── user/UserFlowIT.java
        └── file/FileUploadIT.java
```

---

### Task 1: 仓库基础设施（本地库初始化 + docker-compose + backend/.gitignore）

**Files:**
- Create: `docker-compose.yml`
- Create: `backend/.gitignore`

- [ ] **Step 1: 写 `docker-compose.yml`**

```yaml
services:
  mysql:
    image: mysql:8.0
    container_name: unilink-mysql
    environment:
      MYSQL_ROOT_PASSWORD: root123
      MYSQL_DATABASE: unilink
      MYSQL_USER: unilink
      MYSQL_PASSWORD: unilink123
      TZ: UTC
    command: --character-set-server=utf8mb4 --collation-server=utf8mb4_unicode_ci
    ports:
      - "3306:3306"
    volumes:
      - unilink_mysql_data:/var/lib/mysql
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost", "-uroot", "-proot123"]
      interval: 5s
      timeout: 3s
      retries: 20

  redis:
    image: redis:7-alpine
    container_name: unilink-redis
    ports:
      - "6379:6379"
    volumes:
      - unilink_redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 20

volumes:
  unilink_mysql_data:
  unilink_redis_data:
```

- [ ] **Step 2: 写 `backend/.gitignore`**

```gitignore
target/
.idea/
*.iml
upload*/
.flattened-pom.xml
.DS_Store
```

- [ ] **Step 3: 准备本地数据库与确认本地 Redis（无需 Docker）**

Run:
```bash
MYSQL="/c/Program Files/MySQL/MySQL Server 8.0/bin/mysql.exe"
"$MYSQL" -uroot -p123456 -e "
CREATE DATABASE IF NOT EXISTS unilink CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS unilink_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'unilink'@'localhost' IDENTIFIED BY 'unilink123';
CREATE USER IF NOT EXISTS 'unilink'@'%' IDENTIFIED BY 'unilink123';
GRANT ALL PRIVILEGES ON unilink.* TO 'unilink'@'localhost';
GRANT ALL PRIVILEGES ON unilink.* TO 'unilink'@'%';
GRANT ALL PRIVILEGES ON unilink_test.* TO 'unilink'@'localhost';
GRANT ALL PRIVILEGES ON unilink_test.* TO 'unilink'@'%';
FLUSH PRIVILEGES;"
"$MYSQL" -uunilink -punilink123 -e "SHOW DATABASES;"
/c/Redis-x64-3.2.100/redis-cli.exe ping
```
Expected: `SHOW DATABASES` 能看到 `unilink` 与 `unilink_test`；Redis 返回 `PONG`（未运行时先在 `C:\Redis-x64-3.2.100` 目录执行 `redis-server.exe redis.windows.conf`）。本机没有 Docker，`docker-compose.yml` 仅作为后续部署/标准环境的可选文件保留，本机不执行 `docker compose`。

- [ ] **Step 4: Commit**

```bash
git add docker-compose.yml backend/.gitignore
git commit -m "chore(infra): 添加本地数据库初始化与 docker compose 配置"
```

---

### Task 2: Spring Boot 工程骨架

**Files:**
- Create: `backend/pom.xml`
- Create: `backend/src/main/resources/application.yml`
- Create: `backend/src/test/resources/application-test.yml`
- Create: `backend/src/main/resources/sensitive-words.txt`
- Create: `backend/src/main/java/com/unilink/UniLinkApplication.java`

- [ ] **Step 1: 写 `backend/pom.xml`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <parent>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-parent</artifactId>
        <version>3.3.5</version>
        <relativePath/>
    </parent>

    <groupId>com.unilink</groupId>
    <artifactId>unilink-backend</artifactId>
    <version>1.0.0</version>
    <name>unilink-backend</name>
    <description>UniLink 陌生人交友平台后端</description>

    <properties>
        <java.version>17</java.version>
        <mybatis-plus.version>3.5.7</mybatis-plus.version>
        <jjwt.version>0.12.6</jjwt.version>
        <springdoc.version>2.6.0</springdoc.version>
    </properties>

    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-validation</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-data-redis</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-websocket</artifactId>
        </dependency>

        <dependency>
            <groupId>com.baomidou</groupId>
            <artifactId>mybatis-plus-spring-boot3-starter</artifactId>
            <version>${mybatis-plus.version}</version>
        </dependency>
        <dependency>
            <groupId>com.mysql</groupId>
            <artifactId>mysql-connector-j</artifactId>
            <scope>runtime</scope>
        </dependency>
        <dependency>
            <groupId>org.flywaydb</groupId>
            <artifactId>flyway-core</artifactId>
        </dependency>
        <dependency>
            <groupId>org.flywaydb</groupId>
            <artifactId>flyway-mysql</artifactId>
        </dependency>

        <dependency>
            <groupId>io.jsonwebtoken</groupId>
            <artifactId>jjwt-api</artifactId>
            <version>${jjwt.version}</version>
        </dependency>
        <dependency>
            <groupId>io.jsonwebtoken</groupId>
            <artifactId>jjwt-impl</artifactId>
            <version>${jjwt.version}</version>
            <scope>runtime</scope>
        </dependency>
        <dependency>
            <groupId>io.jsonwebtoken</groupId>
            <artifactId>jjwt-jackson</artifactId>
            <version>${jjwt.version}</version>
            <scope>runtime</scope>
        </dependency>

        <dependency>
            <groupId>org.springdoc</groupId>
            <artifactId>springdoc-openapi-starter-webmvc-ui</artifactId>
            <version>${springdoc.version}</version>
        </dependency>

        <dependency>
            <groupId>org.projectlombok</groupId>
            <artifactId>lombok</artifactId>
            <optional>true</optional>
        </dependency>

        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-test</artifactId>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.springframework.security</groupId>
            <artifactId>spring-security-test</artifactId>
            <scope>test</scope>
        </dependency>
    </dependencies>

    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
                <configuration>
                    <excludes>
                        <exclude>
                            <groupId>org.projectlombok</groupId>
                            <artifactId>lombok</artifactId>
                        </exclude>
                    </excludes>
                </configuration>
            </plugin>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-surefire-plugin</artifactId>
                <configuration>
                    <includes>
                        <pattern>**/*Test.java</pattern>
                        <pattern>**/*IT.java</pattern>
                    </includes>
                </configuration>
            </plugin>
        </plugins>
    </build>
</project>
```

- [ ] **Step 2: 写 `backend/src/main/resources/application.yml`**

```yaml
server:
  port: 8080

spring:
  datasource:
    url: jdbc:mysql://localhost:3306/unilink?useUnicode=true&characterEncoding=utf8&serverTimezone=UTC&connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true&allowPublicKeyRetrieval=true&useSSL=false
    username: unilink
    password: unilink123
    driver-class-name: com.mysql.cj.jdbc.Driver
  data:
    redis:
      host: localhost
      port: 6379
  flyway:
    enabled: true
    locations: classpath:db/migration
  servlet:
    multipart:
      max-file-size: 10MB
      max-request-size: 12MB
  jackson:
    serialization:
      write-dates-as-timestamps: false

mybatis-plus:
  configuration:
    map-underscore-to-camel-case: true
  global-config:
    db-config:
      id-type: auto
  mapper-locations: classpath*:com/unilink/**/mapper/*.xml

unilink:
  jwt:
    secret: ${JWT_SECRET:unilink-dev-secret-please-change-in-production-0123456789}
    expire-hours: 168
  upload:
    dir: uploads
  admin:
    username: ${ADMIN_USERNAME:admin}
    password: ${ADMIN_PASSWORD:Admin@123456}

springdoc:
  swagger-ui:
    path: /swagger-ui.html
```

- [ ] **Step 3: 写 `backend/src/test/resources/application-test.yml`**

```yaml
spring:
  datasource:
    url: jdbc:mysql://localhost:3306/unilink_test?useUnicode=true&characterEncoding=utf8&serverTimezone=UTC&connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true&allowPublicKeyRetrieval=true&useSSL=false
    username: unilink
    password: unilink123
    driver-class-name: com.mysql.cj.jdbc.Driver
  data:
    redis:
      host: localhost
      port: 6379
      database: 1
  flyway:
    enabled: true
    clean-disabled: false

unilink:
  upload:
    dir: ${java.io.tmpdir}/unilink-test-uploads
```

（测试专用配置放在 `src/test/resources`，不进入生产 jar。集成测试连接本机 MySQL 测试库 `unilink_test` 与本地 Redis db 1（与开发 db 0 隔离）；`TestFlywayConfig` 在测试上下文启动时执行 Flyway clean + migrate 重置表结构，`AbstractIntegrationTest` 在每条测试前 flushDb 清空测试库 Redis。）

- [ ] **Step 4: 写 `backend/src/main/resources/sensitive-words.txt`**

```
# 示例敏感词库，一行一个词，# 开头为注释；上线前替换为完整词库
代开发票
刷单
裸聊
```

- [ ] **Step 5: 写 `backend/src/main/java/com/unilink/UniLinkApplication.java`**

```java
package com.unilink;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@MapperScan("com.unilink.**.mapper")
@EnableScheduling
public class UniLinkApplication {

    public static void main(String[] args) {
        SpringApplication.run(UniLinkApplication.class, args);
    }
}
```

- [ ] **Step 6: 生成 Maven Wrapper 并验证编译**

Run: `cd backend && mvn -N wrapper:wrapper -Dmaven=3.9.9 && ./mvnw.cmd -q -DskipTests compile`
Expected: `BUILD SUCCESS`（`target/classes/com/unilink/UniLinkApplication.class` 生成）。之后所有 Maven 命令统一用 `./mvnw.cmd`。

- [ ] **Step 7: Commit**

```bash
git add backend/pom.xml backend/src/main/resources/application.yml backend/src/test/resources/application-test.yml backend/src/main/resources/sensitive-words.txt backend/src/main/java/com/unilink/UniLinkApplication.java backend/mvnw backend/mvnw.cmd backend/.mvn
git commit -m "chore(backend): 初始化 Spring Boot 工程骨架"
```

---

### Task 3: Flyway 全量 schema + 种子标签 + 测试基类

**Files:**
- Create: `backend/src/test/java/com/unilink/TestFlywayConfig.java`
- Create: `backend/src/test/java/com/unilink/AbstractIntegrationTest.java`
- Create: `backend/src/test/java/com/unilink/migration/FlywaySchemaIT.java`
- Create: `backend/src/main/resources/db/migration/V1__init_schema.sql`
- Create: `backend/src/main/resources/db/migration/V2__seed_tags.sql`

- [ ] **Step 1: 写测试基类 `backend/src/test/java/com/unilink/AbstractIntegrationTest.java`**

```java
package com.unilink;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Import(TestFlywayConfig.class)
public abstract class AbstractIntegrationTest {

    @Autowired
    protected MockMvc mockMvc;

    @Autowired
    protected ObjectMapper objectMapper;

    @Autowired
    private StringRedisTemplate stringRedisTemplate;

    @BeforeEach
    void flushRedis() {
        stringRedisTemplate.getConnectionFactory().getConnection().serverCommands().flushDb();
    }

    private static final AtomicLong SEQ = new AtomicLong(System.currentTimeMillis() % 100_000L);

    protected static String uniqueUsername() {
        return "u" + SEQ.incrementAndGet();
    }

    protected static String uniquePhone() {
        return "13" + String.format("%09d", SEQ.incrementAndGet() % 1_000_000_000L);
    }

    protected String registerAndGetToken(String username, String password, String phone) throws Exception {
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", password, "phone", phone));
        MvcResult res = mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders
                        .post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("token").asText();
    }

    protected String registerFresh() throws Exception {
        return registerAndGetToken(uniqueUsername(), "Passw0rd1", uniquePhone());
    }

    protected void completeOnboarding(String token) throws Exception {
        MvcResult tagsRes = mockMvc.perform(get("/api/tags")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode tags = objectMapper.readTree(tagsRes.getResponse().getContentAsString()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode tag : tags) {
            if (tag.path("isPreset").asBoolean()) {
                ids.add(tag.path("id").asLong());
            }
            if (ids.size() == 3) {
                break;
            }
        }
        String body = objectMapper.writeValueAsString(Map.of(
                "tagIds", ids, "customTags", List.of(), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk());
    }
}
```

- [ ] **Step 1b: 写 `backend/src/test/java/com/unilink/TestFlywayConfig.java`**

```java
package com.unilink;

import org.springframework.boot.autoconfigure.flyway.FlywayMigrationStrategy;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;

@TestConfiguration
public class TestFlywayConfig {

    @Bean
    public FlywayMigrationStrategy cleanMigrateStrategy() {
        return flyway -> {
            flyway.clean();
            flyway.migrate();
        };
    }
}
```

- [ ] **Step 2: 写失败测试 `backend/src/test/java/com/unilink/migration/FlywaySchemaIT.java`**

```java
package com.unilink.migration;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class FlywaySchemaIT extends AbstractIntegrationTest {

    @Autowired
    JdbcTemplate jdbcTemplate;

    @Test
    void creates_all_23_tables() {
        List<String> tables = jdbcTemplate.queryForList(
                "SELECT table_name FROM information_schema.tables " +
                        "WHERE table_schema = DATABASE() AND table_name <> 'flyway_schema_history'",
                String.class);
        assertThat(tables).containsExactlyInAnyOrder(
                "users", "user_profiles", "tags", "user_tags",
                "friend_requests", "friendships", "blocks",
                "teams", "team_members", "team_join_requests", "team_likes", "team_favorites",
                "posts", "post_images", "post_visible_users", "post_likes", "post_favorites", "post_comments",
                "conversations", "conversation_members", "messages",
                "notifications", "reports");
    }

    @Test
    void seeds_28_preset_tags() {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM tags WHERE is_preset = 1", Integer.class);
        assertThat(count).isEqualTo(28);
    }
}
```

- [ ] **Step 3: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=FlywaySchemaIT`
Expected: 测试失败（`creates_all_23_tables` 断言表集合不匹配、`seeds_28_preset_tags` 因 `tags` 表不存在报错）。若报数据库/Redis 连接错误，先确认本机 MySQL80 服务与本地 Redis 已启动（`/c/Redis-x64-3.2.100/redis-cli.exe ping` 返回 PONG）再重跑。

- [ ] **Step 4: 写 `backend/src/main/resources/db/migration/V1__init_schema.sql`（23 张表全量 DDL）**

```sql
CREATE TABLE users (
  id BIGINT NOT NULL AUTO_INCREMENT,
  username VARCHAR(32) NOT NULL,
  password_hash VARCHAR(100) NOT NULL,
  phone VARCHAR(20) NOT NULL,
  email VARCHAR(100) DEFAULT NULL,
  role VARCHAR(16) NOT NULL DEFAULT 'USER',
  status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE',
  onboarding_done TINYINT(1) NOT NULL DEFAULT 0,
  last_active_at DATETIME DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_username (username),
  UNIQUE KEY uk_users_phone (phone),
  UNIQUE KEY uk_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_profiles (
  user_id BIGINT NOT NULL,
  nickname VARCHAR(32) NOT NULL,
  avatar_url VARCHAR(255) DEFAULT NULL,
  gender VARCHAR(16) NOT NULL DEFAULT 'UNKNOWN',
  birthday DATE DEFAULT NULL,
  school VARCHAR(64) DEFAULT NULL,
  major_or_job VARCHAR(64) DEFAULT NULL,
  city VARCHAR(64) DEFAULT NULL,
  bio VARCHAR(255) DEFAULT NULL,
  current_status VARCHAR(100) DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tags (
  id BIGINT NOT NULL AUTO_INCREMENT,
  name VARCHAR(32) NOT NULL,
  category VARCHAR(16) NOT NULL DEFAULT 'INTEREST',
  is_preset TINYINT(1) NOT NULL DEFAULT 0,
  created_by BIGINT DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_tags_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_tags (
  user_id BIGINT NOT NULL,
  tag_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, tag_id),
  KEY idx_user_tags_tag (tag_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE friend_requests (
  id BIGINT NOT NULL AUTO_INCREMENT,
  from_user_id BIGINT NOT NULL,
  to_user_id BIGINT NOT NULL,
  message VARCHAR(100) DEFAULT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  handled_at DATETIME DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_friend_requests_pair (from_user_id, to_user_id),
  KEY idx_friend_requests_to (to_user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE friendships (
  id BIGINT NOT NULL AUTO_INCREMENT,
  user_a_id BIGINT NOT NULL,
  user_b_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_friendships_pair (user_a_id, user_b_id),
  KEY idx_friendships_b (user_b_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE blocks (
  blocker_id BIGINT NOT NULL,
  blocked_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (blocker_id, blocked_id),
  KEY idx_blocks_blocked (blocked_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE teams (
  id BIGINT NOT NULL AUTO_INCREMENT,
  leader_id BIGINT NOT NULL,
  title VARCHAR(50) NOT NULL,
  description VARCHAR(500) DEFAULT NULL,
  cover_url VARCHAR(255) DEFAULT NULL,
  event_time DATETIME DEFAULT NULL,
  location VARCHAR(100) DEFAULT NULL,
  visibility VARCHAR(16) NOT NULL DEFAULT 'PUBLIC',
  join_type VARCHAR(16) NOT NULL DEFAULT 'OPEN',
  join_question VARCHAR(200) DEFAULT NULL,
  password_hash VARCHAR(100) DEFAULT NULL,
  max_members INT DEFAULT NULL,
  announcement VARCHAR(500) DEFAULT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE',
  like_count INT NOT NULL DEFAULT 0,
  favorite_count INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_teams_leader (leader_id),
  KEY idx_teams_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE team_members (
  id BIGINT NOT NULL AUTO_INCREMENT,
  team_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  role VARCHAR(16) NOT NULL DEFAULT 'MEMBER',
  joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_team_members (team_id, user_id),
  KEY idx_team_members_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE team_join_requests (
  id BIGINT NOT NULL AUTO_INCREMENT,
  team_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  answer_text VARCHAR(300) DEFAULT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  handled_at DATETIME DEFAULT NULL,
  PRIMARY KEY (id),
  KEY idx_tjr_team (team_id, status),
  KEY idx_tjr_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE team_likes (
  team_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (team_id, user_id),
  KEY idx_team_likes_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE team_favorites (
  team_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (team_id, user_id),
  KEY idx_team_favorites_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE posts (
  id BIGINT NOT NULL AUTO_INCREMENT,
  author_id BIGINT NOT NULL,
  content TEXT,
  visibility VARCHAR(16) NOT NULL DEFAULT 'PUBLIC',
  expires_at DATETIME DEFAULT NULL,
  like_count INT NOT NULL DEFAULT 0,
  comment_count INT NOT NULL DEFAULT 0,
  favorite_count INT NOT NULL DEFAULT 0,
  deleted TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_posts_author (author_id),
  KEY idx_posts_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE post_images (
  id BIGINT NOT NULL AUTO_INCREMENT,
  post_id BIGINT NOT NULL,
  url VARCHAR(255) NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_post_images_post (post_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE post_visible_users (
  post_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  PRIMARY KEY (post_id, user_id),
  KEY idx_pvu_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE post_likes (
  post_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (post_id, user_id),
  KEY idx_post_likes_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE post_favorites (
  post_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (post_id, user_id),
  KEY idx_post_favorites_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE post_comments (
  id BIGINT NOT NULL AUTO_INCREMENT,
  post_id BIGINT NOT NULL,
  author_id BIGINT NOT NULL,
  root_id BIGINT DEFAULT NULL,
  reply_to_user_id BIGINT DEFAULT NULL,
  content VARCHAR(500) NOT NULL,
  deleted TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_post_comments_post (post_id, root_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE conversations (
  id BIGINT NOT NULL AUTO_INCREMENT,
  type VARCHAR(16) NOT NULL,
  user_a_id BIGINT DEFAULT NULL,
  user_b_id BIGINT DEFAULT NULL,
  team_id BIGINT DEFAULT NULL,
  last_message_at DATETIME DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_conv_private (type, user_a_id, user_b_id),
  UNIQUE KEY uk_conv_team (type, team_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE conversation_members (
  conversation_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  last_read_message_id BIGINT NOT NULL DEFAULT 0,
  history_from_message_id BIGINT NOT NULL DEFAULT 0,
  stranger_msg_count INT NOT NULL DEFAULT 0,
  joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (conversation_id, user_id),
  KEY idx_conv_members_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE messages (
  id BIGINT NOT NULL AUTO_INCREMENT,
  conversation_id BIGINT NOT NULL,
  sender_id BIGINT NOT NULL,
  client_msg_id VARCHAR(64) NOT NULL,
  type VARCHAR(16) NOT NULL DEFAULT 'TEXT',
  content TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_messages_client (sender_id, client_msg_id),
  KEY idx_messages_conv (conversation_id, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE notifications (
  id BIGINT NOT NULL AUTO_INCREMENT,
  user_id BIGINT NOT NULL,
  type VARCHAR(32) NOT NULL,
  actor_id BIGINT DEFAULT NULL,
  target_type VARCHAR(16) DEFAULT NULL,
  target_id BIGINT DEFAULT NULL,
  content VARCHAR(255) NOT NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notifications_user (user_id, is_read, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE reports (
  id BIGINT NOT NULL AUTO_INCREMENT,
  reporter_id BIGINT NOT NULL,
  target_type VARCHAR(16) NOT NULL,
  target_id BIGINT NOT NULL,
  reason VARCHAR(32) NOT NULL,
  description VARCHAR(300) DEFAULT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
  handler_id BIGINT DEFAULT NULL,
  handle_action VARCHAR(32) DEFAULT NULL,
  handled_at DATETIME DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_reports_once (reporter_id, target_type, target_id),
  KEY idx_reports_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] **Step 5: 写 `backend/src/main/resources/db/migration/V2__seed_tags.sql`**

```sql
INSERT INTO tags (name, category, is_preset) VALUES
('音乐', 'INTEREST', 1), ('篮球', 'INTEREST', 1), ('健身', 'INTEREST', 1),
('摄影', 'INTEREST', 1), ('编程', 'INTEREST', 1), ('阅读', 'INTEREST', 1),
('旅行', 'INTEREST', 1), ('游戏', 'INTEREST', 1), ('美食', 'INTEREST', 1),
('电影', 'INTEREST', 1), ('羽毛球', 'INTEREST', 1), ('跑步', 'INTEREST', 1),
('绘画', 'INTEREST', 1), ('宠物', 'INTEREST', 1), ('徒步', 'INTEREST', 1),
('学生', 'IDENTITY', 1), ('职场人', 'IDENTITY', 1), ('研究生', 'IDENTITY', 1),
('教师', 'IDENTITY', 1), ('程序员', 'IDENTITY', 1), ('设计师', 'IDENTITY', 1),
('求职', 'GOAL', 1), ('考研', 'GOAL', 1), ('考公', 'GOAL', 1),
('找搭子', 'GOAL', 1), ('恋爱交友', 'GOAL', 1), ('扩列交友', 'GOAL', 1),
('学英语', 'GOAL', 1);
```

- [ ] **Step 6: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=FlywaySchemaIT`
Expected: `Tests run: 2, Failures: 0, Errors: 0`，`BUILD SUCCESS`。

- [ ] **Step 7: Commit**

```bash
git add backend/src/test/java/com/unilink/TestFlywayConfig.java backend/src/test/java/com/unilink/AbstractIntegrationTest.java backend/src/test/java/com/unilink/migration/FlywaySchemaIT.java backend/src/main/resources/db/migration
git commit -m "feat(db): 添加 23 张表的 Flyway 迁移与预设标签种子数据"
```

---

### Task 4: common 公共层 + MyBatis-Plus 配置

**Files:**
- Create: `backend/src/main/java/com/unilink/common/api/ApiResponse.java`
- Create: `backend/src/main/java/com/unilink/common/api/PageResult.java`
- Create: `backend/src/main/java/com/unilink/common/api/PageUtils.java`
- Create: `backend/src/main/java/com/unilink/common/error/ErrorCode.java`
- Create: `backend/src/main/java/com/unilink/common/error/BusinessException.java`
- Create: `backend/src/main/java/com/unilink/common/error/GlobalExceptionHandler.java`
- Create: `backend/src/main/java/com/unilink/config/MybatisPlusConfig.java`
- Test: `backend/src/test/java/com/unilink/common/error/GlobalExceptionHandlerTest.java`

- [ ] **Step 1: 写单元测试 `GlobalExceptionHandlerTest.java`**

```java
package com.unilink.common.error;

import com.unilink.common.api.ApiResponse;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import static org.assertj.core.api.Assertions.assertThat;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @Test
    void maps_business_exception_to_status_and_code() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleBusiness(new BusinessException(ErrorCode.USERNAME_TAKEN));
        assertThat(res.getStatusCode().value()).isEqualTo(409);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(10001);
        assertThat(res.getBody().message()).isEqualTo("用户名已被占用");
    }

    @Test
    void custom_message_overrides_default() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, "登录失败次数过多，请 8 分钟后再试"));
        assertThat(res.getStatusCode().value()).isEqualTo(429);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().message()).isEqualTo("登录失败次数过多，请 8 分钟后再试");
    }

    @Test
    void null_or_blank_message_falls_back_to_default() {
        ResponseEntity<ApiResponse<Void>> nullMessage = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, null));
        assertThat(nullMessage.getStatusCode().value()).isEqualTo(429);
        assertThat(nullMessage.getBody()).isNotNull();
        assertThat(nullMessage.getBody().message()).isEqualTo("登录失败次数过多，请稍后再试");

        ResponseEntity<ApiResponse<Void>> blankMessage = handler.handleBusiness(
                new BusinessException(ErrorCode.ACCOUNT_LOCKED, "   "));
        assertThat(blankMessage.getBody()).isNotNull();
        assertThat(blankMessage.getBody().message()).isEqualTo("登录失败次数过多，请稍后再试");
    }

    @Test
    void maps_missing_resource_to_404() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleNoResource(
                new NoResourceFoundException(HttpMethod.GET, "/api/nope"));
        assertThat(res.getStatusCode().value()).isEqualTo(404);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40400);
    }

    @Test
    void maps_method_not_supported_to_405() {
        ResponseEntity<ApiResponse<Void>> res = handler.handleMethodNotAllowed(
                new HttpRequestMethodNotSupportedException("PUT"));
        assertThat(res.getStatusCode().value()).isEqualTo(405);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().code()).isEqualTo(40500);
    }
}
```

- [ ] **Step 2: 运行测试确认编译失败（类不存在）**

Run: `cd backend && ./mvnw.cmd test -Dtest=GlobalExceptionHandlerTest`
Expected: 编译错误（`GlobalExceptionHandler`、`BusinessException`、`ErrorCode`、`ApiResponse` 无法解析）。

- [ ] **Step 3: 写 `ApiResponse.java`**

```java
package com.unilink.common.api;

public record ApiResponse<T>(int code, String message, T data) {

    public static <T> ApiResponse<T> ok(T data) {
        return new ApiResponse<>(0, "ok", data);
    }

    public static ApiResponse<Void> ok() {
        return new ApiResponse<>(0, "ok", null);
    }

    public static <T> ApiResponse<T> error(int code, String message) {
        return new ApiResponse<>(code, message, null);
    }
}
```

- [ ] **Step 4: 写 `PageResult.java`**

```java
package com.unilink.common.api;

import java.util.List;

public record PageResult<T>(List<T> list, long total, int page, int pageSize) {
}
```

- [ ] **Step 5: 写 `PageUtils.java`**

```java
package com.unilink.common.api;

import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import java.util.List;

public final class PageUtils {

    private PageUtils() {
    }

    public static <T> Page<T> of(Integer page, Integer pageSize) {
        int p = (page == null || page < 1) ? 1 : page;
        int s = (pageSize == null) ? 20 : Math.min(Math.max(pageSize, 1), 50);
        return new Page<>(p, s);
    }

    public static <T, R> PageResult<R> result(IPage<T> page, List<R> list) {
        return new PageResult<>(list, page.getTotal(), (int) page.getCurrent(), (int) page.getSize());
    }
}
```

- [ ] **Step 6: 写 `ErrorCode.java`**

```java
package com.unilink.common.error;

import org.springframework.http.HttpStatus;

public enum ErrorCode {
    OK(0, HttpStatus.OK, "ok"),
    BAD_REQUEST(40000, HttpStatus.BAD_REQUEST, "请求参数错误"),
    VALIDATION_FAILED(40001, HttpStatus.BAD_REQUEST, "参数校验失败"),
    SENSITIVE_WORD(40002, HttpStatus.BAD_REQUEST, "内容包含敏感词"),
    UNAUTHORIZED(40100, HttpStatus.UNAUTHORIZED, "未登录或登录已过期"),
    FORBIDDEN(40300, HttpStatus.FORBIDDEN, "没有权限"),
    ONBOARDING_REQUIRED(40301, HttpStatus.FORBIDDEN, "请先完成新手引导"),
    NOT_FOUND(40400, HttpStatus.NOT_FOUND, "资源不存在"),
    USER_NOT_FOUND(40401, HttpStatus.NOT_FOUND, "用户不存在或无法查看"),
    CONFLICT(40900, HttpStatus.CONFLICT, "操作冲突，请稍后再试"),
    RATE_LIMITED(42900, HttpStatus.TOO_MANY_REQUESTS, "操作过于频繁，请稍后再试"),
    METHOD_NOT_ALLOWED(40500, HttpStatus.METHOD_NOT_ALLOWED, "请求方法不支持"),
    INTERNAL_ERROR(50000, HttpStatus.INTERNAL_SERVER_ERROR, "服务器开小差了"),
    USERNAME_TAKEN(10001, HttpStatus.CONFLICT, "用户名已被占用"),
    PHONE_TAKEN(10002, HttpStatus.CONFLICT, "手机号已被注册"),
    EMAIL_TAKEN(10003, HttpStatus.CONFLICT, "邮箱已被使用"),
    BAD_CREDENTIALS(10004, HttpStatus.BAD_REQUEST, "用户名或密码错误"),
    ACCOUNT_LOCKED(10005, HttpStatus.TOO_MANY_REQUESTS, "登录失败次数过多，请稍后再试"),
    ACCOUNT_BANNED(10006, HttpStatus.FORBIDDEN, "账号已被封禁"),
    OLD_PASSWORD_WRONG(10007, HttpStatus.BAD_REQUEST, "旧密码不正确"),
    TAG_COUNT_INVALID(10008, HttpStatus.BAD_REQUEST, "标签数量需在 3~15 个之间");

    private final int code;
    private final HttpStatus httpStatus;
    private final String message;

    ErrorCode(int code, HttpStatus httpStatus, String message) {
        this.code = code;
        this.httpStatus = httpStatus;
        this.message = message;
    }

    public int getCode() {
        return code;
    }

    public HttpStatus getHttpStatus() {
        return httpStatus;
    }

    public String getMessage() {
        return message;
    }
}
```

- [ ] **Step 7: 写 `BusinessException.java`**

```java
package com.unilink.common.error;

public class BusinessException extends RuntimeException {

    private final ErrorCode errorCode;

    public BusinessException(ErrorCode errorCode) {
        super(errorCode.getMessage());
        this.errorCode = errorCode;
    }

    public BusinessException(ErrorCode errorCode, String message) {
        super((message == null || message.isBlank()) ? errorCode.getMessage() : message);
        this.errorCode = errorCode;
    }

    public ErrorCode getErrorCode() {
        return errorCode;
    }
}
```

- [ ] **Step 8: 写 `GlobalExceptionHandler.java`**

```java
package com.unilink.common.error;

import com.unilink.common.api.ApiResponse;
import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.validation.FieldError;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<ApiResponse<Void>> handleBusiness(BusinessException e) {
        ErrorCode ec = e.getErrorCode();
        return ResponseEntity.status(ec.getHttpStatus())
                .body(ApiResponse.error(ec.getCode(), e.getMessage()));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiResponse<Void>> handleValidation(MethodArgumentNotValidException e) {
        FieldError fieldError = e.getBindingResult().getFieldErrors().stream().findFirst().orElse(null);
        String message = fieldError == null ? ErrorCode.VALIDATION_FAILED.getMessage() : fieldError.getDefaultMessage();
        return ResponseEntity.status(ErrorCode.VALIDATION_FAILED.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.VALIDATION_FAILED.getCode(), message));
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiResponse<Void>> handleUnreadable(HttpMessageNotReadableException e) {
        return ResponseEntity.status(ErrorCode.BAD_REQUEST.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.BAD_REQUEST.getCode(), "请求体格式不正确"));
    }

    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<ApiResponse<Void>> handleUploadSize(MaxUploadSizeExceededException e) {
        return ResponseEntity.status(ErrorCode.BAD_REQUEST.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.BAD_REQUEST.getCode(), "图片不能超过 10MB"));
    }

    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ApiResponse<Void>> handleDenied(AccessDeniedException e) {
        return ResponseEntity.status(ErrorCode.FORBIDDEN.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.FORBIDDEN.getCode(), ErrorCode.FORBIDDEN.getMessage()));
    }

    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<ApiResponse<Void>> handleNoResource(NoResourceFoundException e) {
        return ResponseEntity.status(ErrorCode.NOT_FOUND.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.NOT_FOUND.getCode(), ErrorCode.NOT_FOUND.getMessage()));
    }

    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ApiResponse<Void>> handleMethodNotAllowed(HttpRequestMethodNotSupportedException e) {
        return ResponseEntity.status(ErrorCode.METHOD_NOT_ALLOWED.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.METHOD_NOT_ALLOWED.getCode(), ErrorCode.METHOD_NOT_ALLOWED.getMessage()));
    }

    @ExceptionHandler({MissingServletRequestParameterException.class, MethodArgumentTypeMismatchException.class})
    public ResponseEntity<ApiResponse<Void>> handleBadParameter(Exception e) {
        return ResponseEntity.status(ErrorCode.BAD_REQUEST.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.BAD_REQUEST.getCode(), ErrorCode.BAD_REQUEST.getMessage()));
    }

    @ExceptionHandler(ConstraintViolationException.class)
    public ResponseEntity<ApiResponse<Void>> handleConstraintViolation(ConstraintViolationException e) {
        String message = e.getConstraintViolations().stream()
                .map(ConstraintViolation::getMessage)
                .filter(m -> m != null && !m.isBlank())
                .findFirst()
                .orElse(ErrorCode.VALIDATION_FAILED.getMessage());
        return ResponseEntity.status(ErrorCode.VALIDATION_FAILED.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.VALIDATION_FAILED.getCode(), message));
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiResponse<Void>> handleOther(Exception e) {
        log.error("Unhandled exception", e);
        return ResponseEntity.status(ErrorCode.INTERNAL_ERROR.getHttpStatus())
                .body(ApiResponse.error(ErrorCode.INTERNAL_ERROR.getCode(), ErrorCode.INTERNAL_ERROR.getMessage()));
    }
}
```

- [ ] **Step 9: 写 `MybatisPlusConfig.java`**

```java
package com.unilink.config;

import com.baomidou.mybatisplus.annotation.DbType;
import com.baomidou.mybatisplus.extension.plugins.MybatisPlusInterceptor;
import com.baomidou.mybatisplus.extension.plugins.inner.PaginationInnerInterceptor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class MybatisPlusConfig {

    @Bean
    public MybatisPlusInterceptor mybatisPlusInterceptor() {
        MybatisPlusInterceptor interceptor = new MybatisPlusInterceptor();
        interceptor.addInnerInterceptor(new PaginationInnerInterceptor(DbType.MYSQL));
        return interceptor;
    }
}
```

- [ ] **Step 10: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=GlobalExceptionHandlerTest`
Expected: `Tests run: 5, Failures: 0, Errors: 0`。

- [ ] **Step 11: Commit**

```bash
git add backend/src/main/java/com/unilink/common backend/src/main/java/com/unilink/config/MybatisPlusConfig.java backend/src/test/java/com/unilink/common
git commit -m "feat(common): 实现统一响应、错误码与全局异常处理"
```

---

### Task 5: 用户域实体与 Mapper

**Files:**
- Create: `backend/src/main/java/com/unilink/user/entity/{User,UserProfile,Tag,UserTag}.java`
- Create: `backend/src/main/java/com/unilink/user/mapper/{UserMapper,UserProfileMapper,TagMapper,UserTagMapper}.java`
- Test: `backend/src/test/java/com/unilink/user/UserMapperIT.java`

- [ ] **Step 1: 写失败测试 `UserMapperIT.java`**

```java
package com.unilink.user;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class UserMapperIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;
    @Autowired
    UserProfileMapper userProfileMapper;
    @Autowired
    TagMapper tagMapper;
    @Autowired
    UserTagMapper userTagMapper;

    @Test
    void inserts_and_reads_user_entities() {
        User user = new User();
        user.setUsername(uniqueUsername());
        user.setPasswordHash("x");
        user.setPhone(uniquePhone());
        user.setRole("USER");
        user.setStatus("ACTIVE");
        user.setOnboardingDone(false);
        userMapper.insert(user);
        assertThat(user.getId()).isNotNull();

        User loaded = userMapper.selectById(user.getId());
        assertThat(loaded.getUsername()).isEqualTo(user.getUsername());
        assertThat(loaded.getOnboardingDone()).isFalse();
        assertThat(loaded.getCreatedAt()).isNotNull();

        UserProfile profile = new UserProfile();
        profile.setUserId(user.getId());
        profile.setNickname("小野");
        profile.setGender("UNKNOWN");
        userProfileMapper.insert(profile);
        assertThat(userProfileMapper.selectById(user.getId()).getNickname()).isEqualTo("小野");

        Tag preset = tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, "音乐"));
        assertThat(preset).isNotNull();
        assertThat(preset.getIsPreset()).isTrue();

        UserTag link = new UserTag();
        link.setUserId(user.getId());
        link.setTagId(preset.getId());
        userTagMapper.insert(link);
        assertThat(userTagMapper.selectCount(
                new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, user.getId()))).isEqualTo(1L);
    }
}
```

- [ ] **Step 2: 运行测试确认编译失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=UserMapperIT`
Expected: 编译错误（实体与 Mapper 不存在）。

- [ ] **Step 3: 写 `User.java`**

```java
package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("users")
public class User {

    @TableId(type = IdType.AUTO)
    private Long id;
    private String username;
    private String passwordHash;
    private String phone;
    private String email;
    private String role;
    private String status;
    private Boolean onboardingDone;
    private LocalDateTime lastActiveAt;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
}
```

- [ ] **Step 4: 写 `UserProfile.java`**

```java
package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
@TableName("user_profiles")
public class UserProfile {

    @TableId(type = IdType.INPUT)
    private Long userId;
    private String nickname;
    private String avatarUrl;
    private String gender;
    private LocalDate birthday;
    private String school;
    private String majorOrJob;
    private String city;
    private String bio;
    private String currentStatus;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
}
```

- [ ] **Step 5: 写 `Tag.java`**

```java
package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("tags")
public class Tag {

    @TableId(type = IdType.AUTO)
    private Long id;
    private String name;
    private String category;
    private Boolean isPreset;
    private Long createdBy;
    private LocalDateTime createdAt;
}
```

- [ ] **Step 6: 写 `UserTag.java`**

```java
package com.unilink.user.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("user_tags")
public class UserTag {

    private Long userId;
    private Long tagId;
    private LocalDateTime createdAt;
}
```

- [ ] **Step 7: 写 4 个 Mapper 接口**

`backend/src/main/java/com/unilink/user/mapper/UserMapper.java`：

```java
package com.unilink.user.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.user.entity.User;

public interface UserMapper extends BaseMapper<User> {
}
```

`UserProfileMapper.java`：

```java
package com.unilink.user.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.user.entity.UserProfile;

public interface UserProfileMapper extends BaseMapper<UserProfile> {
}
```

`TagMapper.java`：

```java
package com.unilink.user.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.user.entity.Tag;

public interface TagMapper extends BaseMapper<Tag> {
}
```

`UserTagMapper.java`：

```java
package com.unilink.user.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.unilink.user.entity.UserTag;

public interface UserTagMapper extends BaseMapper<UserTag> {
}
```

- [ ] **Step 8: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=UserMapperIT`
Expected: `Tests run: 1, Failures: 0, Errors: 0`。

- [ ] **Step 9: Commit**

```bash
git add backend/src/main/java/com/unilink/user/entity backend/src/main/java/com/unilink/user/mapper backend/src/test/java/com/unilink/user/UserMapperIT.java
git commit -m "feat(user): 添加用户域实体与 Mapper"
```

---

### Task 6: 安全基础（JWT + Redis 会话 + 过滤器链）

**Files:**
- Create: `backend/src/main/java/com/unilink/security/AuthUser.java`
- Create: `backend/src/main/java/com/unilink/security/JwtService.java`
- Create: `backend/src/main/java/com/unilink/security/SessionService.java`
- Create: `backend/src/main/java/com/unilink/security/JwtAuthFilter.java`
- Create: `backend/src/main/java/com/unilink/security/RestAuthHandlers.java`
- Create: `backend/src/main/java/com/unilink/security/SecurityConfig.java`
- Test: `backend/src/test/java/com/unilink/security/JwtServiceTest.java`
- Test: `backend/src/test/java/com/unilink/security/SecurityIT.java`
- Test: `backend/src/test/java/com/unilink/security/SessionServiceIT.java`

- [ ] **Step 1: 写单元测试 `JwtServiceTest.java`**

```java
package com.unilink.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtServiceTest {

    private final JwtService jwt = new JwtService("unit-test-secret-key-0123456789-0123456789", 1);

    @Test
    void generates_and_parses_claims() {
        String token = jwt.generate(7L, "USER", "sid-1");
        Claims claims = jwt.parse(token);
        assertThat(claims.getSubject()).isEqualTo("7");
        assertThat(claims.get("role", String.class)).isEqualTo("USER");
        assertThat(claims.get("sid", String.class)).isEqualTo("sid-1");
    }

    @Test
    void rejects_tampered_token() {
        String token = jwt.generate(7L, "USER", "sid-1") + "x";
        assertThatThrownBy(() -> jwt.parse(token)).isInstanceOf(JwtException.class);
    }
}
```

- [ ] **Step 2: 写集成测试 `SecurityIT.java`**

```java
package com.unilink.security;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class SecurityIT extends AbstractIntegrationTest {

    @Test
    void protected_endpoint_without_token_returns_401_envelope() throws Exception {
        mockMvc.perform(get("/api/auth/me"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value(40100));
    }

    @Test
    void protected_endpoint_with_garbage_token_returns_401() throws Exception {
        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer not-a-jwt"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value(40100));
    }
}
```

- [ ] **Step 2b: 写会话服务集成测试 `SessionServiceIT.java`**

```java
package com.unilink.security;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class SessionServiceIT extends AbstractIntegrationTest {

    @Autowired
    SessionService sessionService;

    @Test
    void creates_and_validates_session_for_bound_user() {
        SessionService.IssuedToken issued = sessionService.create(101L, "USER");
        assertThat(issued.token()).isNotBlank();
        assertThat(sessionService.isValid(issued.sid(), 101L)).isTrue();
        assertThat(sessionService.isValid(issued.sid(), 102L)).isFalse();
    }

    @Test
    void revoke_invalidates_only_that_session() {
        SessionService.IssuedToken first = sessionService.create(201L, "USER");
        SessionService.IssuedToken second = sessionService.create(201L, "USER");
        sessionService.revoke(first.sid());
        assertThat(sessionService.isValid(first.sid(), 201L)).isFalse();
        assertThat(sessionService.isValid(second.sid(), 201L)).isTrue();
    }

    @Test
    void revoke_all_invalidates_existing_sessions_but_new_ones_work() {
        SessionService.IssuedToken old = sessionService.create(301L, "USER");
        sessionService.revokeAll(301L);
        assertThat(sessionService.isValid(old.sid(), 301L)).isFalse();
        SessionService.IssuedToken fresh = sessionService.create(301L, "USER");
        assertThat(sessionService.isValid(fresh.sid(), 301L)).isTrue();
    }

    @Test
    void sessions_of_different_users_are_independent() {
        SessionService.IssuedToken a = sessionService.create(401L, "USER");
        SessionService.IssuedToken b = sessionService.create(402L, "USER");
        sessionService.revokeAll(401L);
        assertThat(sessionService.isValid(a.sid(), 401L)).isFalse();
        assertThat(sessionService.isValid(b.sid(), 402L)).isTrue();
    }
}
```

- [ ] **Step 3: 运行测试确认编译失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=JwtServiceTest,SecurityIT,SessionServiceIT`
Expected: 编译错误（安全相关类不存在）。

- [ ] **Step 4: 写 `AuthUser.java`**

```java
package com.unilink.security;

public record AuthUser(Long id, String role, String sid) {

    public boolean isAdmin() {
        return "ADMIN".equals(role);
    }
}
```

- [ ] **Step 5: 写 `JwtService.java`**

```java
package com.unilink.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtParser;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

@Component
public class JwtService {

    private final SecretKey key;
    private final JwtParser parser;
    private final long expireMillis;

    public JwtService(@Value("${unilink.jwt.secret}") String secret,
                      @Value("${unilink.jwt.expire-hours:168}") long expireHours) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.parser = Jwts.parser().verifyWith(key).build();
        this.expireMillis = expireHours * 3600_000L;
    }

    public String generate(Long userId, String role, String sid) {
        Date now = new Date();
        return Jwts.builder()
                .subject(String.valueOf(userId))
                .claim("role", role)
                .claim("sid", sid)
                .issuedAt(now)
                .expiration(new Date(now.getTime() + expireMillis))
                .signWith(key)
                .compact();
    }

    public Claims parse(String token) {
        return parser.parseSignedClaims(token).getPayload();
    }

    public long getExpireMillis() {
        return expireMillis;
    }
}
```

- [ ] **Step 6: 写 `SessionService.java`**

```java
package com.unilink.security;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.UUID;

@Service
public class SessionService {

    private static final String SESSION_PREFIX = "session:";
    private static final String VERSION_PREFIX = "user:session-ver:";

    private final StringRedisTemplate redis;
    private final JwtService jwtService;

    public SessionService(StringRedisTemplate redis, JwtService jwtService) {
        this.redis = redis;
        this.jwtService = jwtService;
    }

    public record IssuedToken(String token, String sid) {
    }

    public IssuedToken create(Long userId, String role) {
        String sid = UUID.randomUUID().toString();
        Duration ttl = Duration.ofMillis(jwtService.getExpireMillis());
        redis.opsForValue().set(SESSION_PREFIX + sid, userId + ":" + currentVersion(userId), ttl);
        return new IssuedToken(jwtService.generate(userId, role, sid), sid);
    }

    public boolean isValid(String sid, Long userId) {
        String value = redis.opsForValue().get(SESSION_PREFIX + sid);
        return value != null && value.equals(userId + ":" + currentVersion(userId));
    }

    public void revoke(String sid) {
        redis.delete(SESSION_PREFIX + sid);
    }

    public void revokeAll(Long userId) {
        redis.opsForValue().increment(VERSION_PREFIX + userId);
    }

    private String currentVersion(Long userId) {
        String version = redis.opsForValue().get(VERSION_PREFIX + userId);
        return version == null ? "0" : version;
    }
}
```

- [ ] **Step 7: 写 `JwtAuthFilter.java`**

```java
package com.unilink.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

public class JwtAuthFilter extends OncePerRequestFilter {

    private final JwtService jwtService;
    private final SessionService sessionService;

    public JwtAuthFilter(JwtService jwtService, SessionService sessionService) {
        this.jwtService = jwtService;
        this.sessionService = sessionService;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String header = request.getHeader("Authorization");
        if (header != null && header.startsWith("Bearer ")) {
            String token = header.substring(7);
            try {
                Claims claims = jwtService.parse(token);
                Long userId = Long.valueOf(claims.getSubject());
                String sid = claims.get("sid", String.class);
                String role = claims.get("role", String.class);
                if (sid != null && role != null && sessionService.isValid(sid, userId)) {
                    AuthUser user = new AuthUser(userId, role, sid);
                    var authentication = new UsernamePasswordAuthenticationToken(
                            user, null, List.of(new SimpleGrantedAuthority("ROLE_" + role)));
                    SecurityContextHolder.getContext().setAuthentication(authentication);
                }
            } catch (JwtException | IllegalArgumentException ignored) {
                SecurityContextHolder.clearContext();
            }
        }
        chain.doFilter(request, response);
    }
}
```

- [ ] **Step 8: 写 `RestAuthHandlers.java`**

```java
package com.unilink.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.common.api.ApiResponse;
import com.unilink.common.error.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.stereotype.Component;

import java.io.IOException;

@Component
public class RestAuthHandlers implements AuthenticationEntryPoint, AccessDeniedHandler {

    private final ObjectMapper objectMapper;

    public RestAuthHandlers(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response,
                         AuthenticationException authException) throws IOException {
        write(response, ErrorCode.UNAUTHORIZED);
    }

    @Override
    public void handle(HttpServletRequest request, HttpServletResponse response,
                       AccessDeniedException accessDeniedException) throws IOException {
        write(response, ErrorCode.FORBIDDEN);
    }

    private void write(HttpServletResponse response, ErrorCode ec) throws IOException {
        response.setStatus(ec.getHttpStatus().value());
        response.setContentType("application/json;charset=UTF-8");
        response.getWriter().write(objectMapper.writeValueAsString(
                ApiResponse.error(ec.getCode(), ec.getMessage())));
    }
}
```

- [ ] **Step 9: 写 `SecurityConfig.java`（此任务先不接引导门禁，Task 9 再加入）**

```java
package com.unilink.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {

    private final JwtService jwtService;
    private final SessionService sessionService;
    private final RestAuthHandlers restAuthHandlers;

    public SecurityConfig(JwtService jwtService, SessionService sessionService,
                          RestAuthHandlers restAuthHandlers) {
        this.jwtService = jwtService;
        this.sessionService = sessionService;
        this.restAuthHandlers = restAuthHandlers;
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        JwtAuthFilter jwtAuthFilter = new JwtAuthFilter(jwtService, sessionService);
        http
                .csrf(AbstractHttpConfigurer::disable)
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/api/auth/register", "/api/auth/login").permitAll()
                        .requestMatchers("/uploads/**", "/swagger-ui/**", "/swagger-ui.html", "/v3/api-docs/**").permitAll()
                        .requestMatchers("/ws/**").permitAll()
                        .requestMatchers("/api/admin/**").hasRole("ADMIN")
                        .anyRequest().authenticated())
                .exceptionHandling(eh -> eh
                        .authenticationEntryPoint(restAuthHandlers)
                        .accessDeniedHandler(restAuthHandlers))
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(List.of("*"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        config.setAllowCredentials(true);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
```

- [ ] **Step 10: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=JwtServiceTest,SecurityIT,SessionServiceIT`
Expected: `JwtServiceTest` 2 个通过、`SecurityIT` 2 个通过、`SessionServiceIT` 4 个通过（共 8 个）。

- [ ] **Step 11: Commit**

```bash
git add backend/src/main/java/com/unilink/security backend/src/test/java/com/unilink/security
git commit -m "feat(security): 实现 JWT 服务、Redis 会话与安全过滤器链"
```

---

### Task 7: auth（注册/登录/登出/me）+ 用户基础读取

**Files:**
- Create: `backend/src/main/java/com/unilink/auth/dto/RegisterRequest.java`
- Create: `backend/src/main/java/com/unilink/auth/dto/LoginRequest.java`
- Create: `backend/src/main/java/com/unilink/auth/dto/AuthResponse.java`
- Create: `backend/src/main/java/com/unilink/user/dto/TagDto.java`
- Create: `backend/src/main/java/com/unilink/user/dto/MeResponse.java`
- Create: `backend/src/main/java/com/unilink/user/service/UserService.java`（本任务只含 `getMe`/`buildMe`/`loadTags`，Task 10 扩展）
- Create: `backend/src/main/java/com/unilink/auth/service/AuthService.java`
- Create: `backend/src/main/java/com/unilink/auth/controller/AuthController.java`
- Create: `backend/src/main/java/com/unilink/user/controller/UserController.java`（本任务只含 `GET /api/users/me`，Task 10 扩展）
- Test: `backend/src/test/java/com/unilink/auth/AuthFlowIT.java`

- [ ] **Step 1: 写失败测试 `AuthFlowIT.java`**

```java
package com.unilink.auth;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AuthFlowIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;

    @Test
    void register_returns_token_and_me() throws Exception {
        String username = uniqueUsername();
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Passw0rd1", "phone", uniquePhone()));
        mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(0))
                .andExpect(jsonPath("$.data.token").isNotEmpty())
                .andExpect(jsonPath("$.data.user.username").value(username))
                .andExpect(jsonPath("$.data.user.onboardingDone").value(false))
                .andExpect(jsonPath("$.data.user.profile.nickname").value(username));
    }

    @Test
    void register_duplicate_username_returns_409_10001() throws Exception {
        String username = uniqueUsername();
        registerAndGetToken(username, "Passw0rd1", uniquePhone());
        String body = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Passw0rd1", "phone", uniquePhone()));
        mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(10001));
    }

    @Test
    void register_weak_password_returns_400_40001() throws Exception {
        String body = objectMapper.writeValueAsString(Map.of(
                "username", uniqueUsername(), "password", "12345678", "phone", uniquePhone()));
        mockMvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40001));
    }

    @Test
    void login_then_me_and_users_me() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        String loginBody = objectMapper.writeValueAsString(Map.of("username", username, "password", "Passw0rd1"));
        MvcResult res = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON).content(loginBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.token").isNotEmpty())
                .andReturn();
        JsonNode node = objectMapper.readTree(res.getResponse().getContentAsString());
        String token = node.path("data").path("token").asText();

        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value(username));
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.username").value(username));
    }

    @Test
    void five_wrong_passwords_lock_login() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        String wrong = objectMapper.writeValueAsString(Map.of("username", username, "password", "WrongPass1"));
        for (int i = 0; i < 5; i++) {
            mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value(10004));
        }
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrong))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(10005));
    }

    @Test
    void lockout_is_case_insensitive_on_username() throws Exception {
        String username = "MixCase" + (System.currentTimeMillis() % 10_000_000L);
        registerAndGetToken(username, "Passw0rd1", uniquePhone());
        String wrongLower = objectMapper.writeValueAsString(
                Map.of("username", username.toLowerCase(), "password", "WrongPass1"));
        for (int i = 0; i < 5; i++) {
            mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrongLower))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value(10004));
        }
        String wrongUpper = objectMapper.writeValueAsString(
                Map.of("username", username.toUpperCase(), "password", "WrongPass1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(wrongUpper))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value(10005));
    }

    @Test
    void banned_user_cannot_login() throws Exception {
        String username = uniqueUsername();
        String phone = uniquePhone();
        registerAndGetToken(username, "Passw0rd1", phone);
        User user = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, username));
        user.setStatus("BANNED");
        userMapper.updateById(user);
        String body = objectMapper.writeValueAsString(Map.of("username", username, "password", "Passw0rd1"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(10006));
    }

    @Test
    void logout_invalidates_token() throws Exception {
        String token = registerFresh();
        mockMvc.perform(post("/api/auth/logout").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value(40100));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=AuthFlowIT`
Expected: 测试失败（`/api/auth/register` 返回 401 或 404，无对应接口；DTO 类也未创建，先补 DTO 后编译通过再看到运行期失败亦可）。

- [ ] **Step 3: 写 DTO：`RegisterRequest.java`**

```java
package com.unilink.auth.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record RegisterRequest(
        @NotBlank(message = "用户名不能为空")
        @Pattern(regexp = "^[A-Za-z0-9_]{4,20}$", message = "用户名需为 4-20 位字母、数字或下划线")
        String username,

        @NotBlank(message = "密码不能为空")
        @Pattern(regexp = "^(?=.*[A-Za-z])(?=.*\\d).{8,32}$", message = "密码需为 8-32 位且同时包含字母和数字")
        String password,

        @NotBlank(message = "手机号不能为空")
        @Pattern(regexp = "^1\\d{10}$", message = "手机号格式不正确")
        String phone,

        @Email(message = "邮箱格式不正确")
        String email
) {
}
```

- [ ] **Step 4: 写 `LoginRequest.java`**

```java
package com.unilink.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record LoginRequest(
        @NotBlank(message = "用户名不能为空")
        @Size(max = 32, message = "用户名或密码格式不正确")
        String username,

        @NotBlank(message = "密码不能为空")
        @Size(max = 64, message = "用户名或密码格式不正确")
        String password
) {
}
```

- [ ] **Step 5: 写 `TagDto.java` 与 `MeResponse.java`**

`backend/src/main/java/com/unilink/user/dto/TagDto.java`：

```java
package com.unilink.user.dto;

public record TagDto(Long id, String name, String category, boolean isPreset) {
}
```

`backend/src/main/java/com/unilink/user/dto/MeResponse.java`：

```java
package com.unilink.user.dto;

import java.time.LocalDate;
import java.util.List;

public record MeResponse(
        Long id,
        String username,
        String phone,
        String email,
        String role,
        boolean onboardingDone,
        ProfileDto profile
) {
    public record ProfileDto(
            Long userId,
            String nickname,
            String avatarUrl,
            String gender,
            LocalDate birthday,
            String school,
            String majorOrJob,
            String city,
            String bio,
            String currentStatus,
            List<TagDto> tags
    ) {
    }
}
```

- [ ] **Step 6: 写 `AuthResponse.java`**

```java
package com.unilink.auth.dto;

import com.unilink.user.dto.MeResponse;

public record AuthResponse(String token, MeResponse user) {
}
```

- [ ] **Step 7: 写 `UserService.java`（基础版）**

```java
package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.TagDto;
import com.unilink.user.entity.Tag;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class UserService {

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserTagMapper userTagMapper;
    private final TagMapper tagMapper;

    public UserService(UserMapper userMapper, UserProfileMapper userProfileMapper,
                       UserTagMapper userTagMapper, TagMapper tagMapper) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userTagMapper = userTagMapper;
        this.tagMapper = tagMapper;
    }

    public MeResponse getMe(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED);
        }
        return buildMe(user);
    }

    public MeResponse buildMe(User user) {
        UserProfile profile = userProfileMapper.selectById(user.getId());
        List<TagDto> tags = loadTags(user.getId());
        MeResponse.ProfileDto dto;
        if (profile == null) {
            dto = new MeResponse.ProfileDto(user.getId(), user.getUsername(), null, "UNKNOWN",
                    null, null, null, null, null, null, tags);
        } else {
            dto = new MeResponse.ProfileDto(user.getId(), profile.getNickname(), profile.getAvatarUrl(),
                    profile.getGender(), profile.getBirthday(), profile.getSchool(), profile.getMajorOrJob(),
                    profile.getCity(), profile.getBio(), profile.getCurrentStatus(), tags);
        }
        return new MeResponse(user.getId(), user.getUsername(), user.getPhone(), user.getEmail(),
                user.getRole(), Boolean.TRUE.equals(user.getOnboardingDone()), dto);
    }

    private List<TagDto> loadTags(Long userId) {
        List<UserTag> links = userTagMapper.selectList(
                new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, userId));
        if (links.isEmpty()) {
            return List.of();
        }
        List<Long> ids = links.stream().map(UserTag::getTagId).toList();
        return tagMapper.selectBatchIds(ids).stream()
                .map(t -> new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset())))
                .toList();
    }
}
```

- [ ] **Step 8: 写 `AuthService.java`**

```java
package com.unilink.auth.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.unilink.auth.dto.AuthResponse;
import com.unilink.auth.dto.LoginRequest;
import com.unilink.auth.dto.RegisterRequest;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.security.AuthUser;
import com.unilink.security.SessionService;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.service.UserService;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.TimeUnit;

@Service
public class AuthService {

    private static final int MAX_LOGIN_FAILURES = 5;
    private static final Duration LOCK_DURATION = Duration.ofMinutes(10);
    private static final DefaultRedisScript<Long> INCR_WITH_TTL = new DefaultRedisScript<>(
            "local c = redis.call('INCR', KEYS[1]) if c == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end return c",
            Long.class);

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final PasswordEncoder passwordEncoder;
    private final SessionService sessionService;
    private final UserService userService;
    private final StringRedisTemplate redis;
    private final String dummyHash;

    public AuthService(UserMapper userMapper, UserProfileMapper userProfileMapper,
                       PasswordEncoder passwordEncoder, SessionService sessionService,
                       UserService userService, StringRedisTemplate redis) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.passwordEncoder = passwordEncoder;
        this.sessionService = sessionService;
        this.userService = userService;
        this.redis = redis;
        this.dummyHash = passwordEncoder.encode("dummy-password");
    }

    @Transactional
    public AuthResponse register(RegisterRequest req) {
        String email = normalizeEmail(req.email());
        if (userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getUsername, req.username())) > 0) {
            throw new BusinessException(ErrorCode.USERNAME_TAKEN);
        }
        if (userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getPhone, req.phone())) > 0) {
            throw new BusinessException(ErrorCode.PHONE_TAKEN);
        }
        if (email != null && userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getEmail, email)) > 0) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }

        User user = new User();
        user.setUsername(req.username());
        user.setPasswordHash(passwordEncoder.encode(req.password()));
        user.setPhone(req.phone());
        user.setEmail(email);
        user.setRole("USER");
        user.setStatus("ACTIVE");
        user.setOnboardingDone(false);
        try {
            userMapper.insert(user);
            UserProfile profile = new UserProfile();
            profile.setUserId(user.getId());
            profile.setNickname(req.username());
            profile.setGender("UNKNOWN");
            userProfileMapper.insert(profile);
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.CONFLICT, "用户名、手机号或邮箱已被使用");
        }
        SessionService.IssuedToken issued = sessionService.create(user.getId(), user.getRole());
        return new AuthResponse(issued.token(), userService.buildMe(user));
    }

    public AuthResponse login(LoginRequest req) {
        String failKey = "login:fail:" + req.username().toLowerCase(Locale.ROOT);
        String failVal = redis.opsForValue().get(failKey);
        long failures = failVal == null ? 0 : Long.parseLong(failVal);
        if (failures >= MAX_LOGIN_FAILURES) {
            Long ttl = redis.getExpire(failKey, TimeUnit.SECONDS);
            long minutes = (ttl == null || ttl < 0) ? 10 : Math.max(1, (ttl + 59) / 60);
            throw new BusinessException(ErrorCode.ACCOUNT_LOCKED, "登录失败次数过多，请 " + minutes + " 分钟后再试");
        }
        User user = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, req.username()));
        boolean passwordOk = user != null && passwordEncoder.matches(req.password(), user.getPasswordHash());
        if (user == null) {
            passwordEncoder.matches(req.password(), dummyHash);
        }
        if (!passwordOk) {
            redis.execute(INCR_WITH_TTL, List.of(failKey), String.valueOf(LOCK_DURATION.toSeconds()));
            throw new BusinessException(ErrorCode.BAD_CREDENTIALS);
        }
        if ("BANNED".equals(user.getStatus())) {
            throw new BusinessException(ErrorCode.ACCOUNT_BANNED);
        }
        redis.delete(failKey);
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, user.getId())
                .set(User::getLastActiveAt, LocalDateTime.now(ZoneOffset.UTC)));
        SessionService.IssuedToken issued = sessionService.create(user.getId(), user.getRole());
        return new AuthResponse(issued.token(), userService.buildMe(user));
    }

    public void logout(AuthUser me) {
        sessionService.revoke(me.sid());
    }

    private String normalizeEmail(String email) {
        if (email == null || email.isBlank()) {
            return null;
        }
        return email.strip().toLowerCase();
    }
}
```

- [ ] **Step 9: 写 `AuthController.java`**

```java
package com.unilink.auth.controller;

import com.unilink.auth.dto.AuthResponse;
import com.unilink.auth.dto.LoginRequest;
import com.unilink.auth.dto.RegisterRequest;
import com.unilink.auth.service.AuthService;
import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.service.UserService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;
    private final UserService userService;

    public AuthController(AuthService authService, UserService userService) {
        this.authService = authService;
        this.userService = userService;
    }

    @PostMapping("/register")
    public ApiResponse<AuthResponse> register(@Valid @RequestBody RegisterRequest req) {
        return ApiResponse.ok(authService.register(req));
    }

    @PostMapping("/login")
    public ApiResponse<AuthResponse> login(@Valid @RequestBody LoginRequest req) {
        return ApiResponse.ok(authService.login(req));
    }

    @PostMapping("/logout")
    public ApiResponse<Void> logout(@AuthenticationPrincipal AuthUser me) {
        authService.logout(me);
        return ApiResponse.ok();
    }

    @GetMapping("/me")
    public ApiResponse<MeResponse> me(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(userService.getMe(me.id()));
    }
}
```

- [ ] **Step 10: 写 `UserController.java`（最小版）**

```java
package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.service.UserService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/me")
    public ApiResponse<MeResponse> me(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(userService.getMe(me.id()));
    }
}
```

- [ ] **Step 11: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=AuthFlowIT`
Expected: `Tests run: 8, Failures: 0, Errors: 0`。

- [ ] **Step 12: Commit**

```bash
git add backend/src/main/java/com/unilink/auth backend/src/main/java/com/unilink/user
git add backend/src/test/java/com/unilink/auth/AuthFlowIT.java
git commit -m "feat(auth): 实现注册、登录、登出与当前用户接口及失败锁定"
```

---

### Task 8: 敏感词过滤

**Files:**
- Create: `backend/src/main/java/com/unilink/common/sensitive/SensitiveWordFilter.java`
- Test: `backend/src/test/java/com/unilink/common/sensitive/SensitiveWordFilterTest.java`

- [ ] **Step 1: 写失败测试 `SensitiveWordFilterTest.java`**

```java
package com.unilink.common.sensitive;

import com.unilink.common.error.BusinessException;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class SensitiveWordFilterTest {

    @Test
    void detects_configured_word() throws Exception {
        SensitiveWordFilter filter = new SensitiveWordFilter();
        filter.load();
        assertThatThrownBy(() -> filter.check("正常内容", "这里有刷单信息"))
                .isInstanceOf(BusinessException.class)
                .hasMessage("内容包含敏感词");
    }

    @Test
    void passes_clean_text() throws Exception {
        SensitiveWordFilter filter = new SensitiveWordFilter();
        filter.load();
        assertThatCode(() -> filter.check("今天天气不错", null)).doesNotThrowAnyException();
    }
}
```

- [ ] **Step 2: 运行测试确认编译失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=SensitiveWordFilterTest`
Expected: 编译错误（`SensitiveWordFilter` 不存在）。

- [ ] **Step 3: 写 `SensitiveWordFilter.java`**

```java
package com.unilink.common.sensitive;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import jakarta.annotation.PostConstruct;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

@Component
public class SensitiveWordFilter {

    private List<String> words = List.of();

    @PostConstruct
    public void load() throws IOException {
        List<String> loaded = new ArrayList<>();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(
                new ClassPathResource("sensitive-words.txt").getInputStream(), StandardCharsets.UTF_8))) {
            String line;
            while ((line = reader.readLine()) != null) {
                String word = line.strip();
                if (!word.isEmpty() && !word.startsWith("#")) {
                    loaded.add(word);
                }
            }
        }
        this.words = List.copyOf(loaded);
    }

    public void check(String... texts) {
        for (String text : texts) {
            if (text == null) {
                continue;
            }
            for (String word : words) {
                if (text.contains(word)) {
                    throw new BusinessException(ErrorCode.SENSITIVE_WORD);
                }
            }
        }
    }
}
```

- [ ] **Step 4: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=SensitiveWordFilterTest`
Expected: `Tests run: 2, Failures: 0, Errors: 0`。

- [ ] **Step 5: Commit**

```bash
git add backend/src/main/java/com/unilink/common/sensitive backend/src/test/java/com/unilink/common/sensitive
git commit -m "feat(common): 实现可配置的敏感词过滤"
```

---

### Task 9: 引导门禁（OnboardingGateFilter）

**Files:**
- Create: `backend/src/main/java/com/unilink/security/OnboardingGateFilter.java`
- Modify: `backend/src/main/java/com/unilink/security/SecurityConfig.java`
- Test: `backend/src/test/java/com/unilink/security/OnboardingGateIT.java`

- [ ] **Step 1: 写失败测试 `OnboardingGateIT.java`**

```java
package com.unilink.security;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class OnboardingGateIT extends AbstractIntegrationTest {

    @Autowired
    private UserMapper userMapper;

    @Test
    void new_user_is_blocked_from_non_allowlisted_endpoints() throws Exception {
        String token = registerFresh();
        mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));
        mockMvc.perform(get("/api/tags/1/users").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));
    }

    @Test
    void new_user_can_still_access_allowlisted_endpoints() throws Exception {
        String token = registerFresh();
        mockMvc.perform(get("/api/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/auth/logout").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
    }

    @Test
    void onboarded_user_passes_the_gate() throws Exception {
        String username = uniqueUsername();
        String token = registerAndGetToken(username, "Passw0rd1", uniquePhone());
        User user = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getUsername, username));
        User patch = new User();
        patch.setId(user.getId());
        patch.setOnboardingDone(true);
        userMapper.updateById(patch);

        mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value(40400));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=OnboardingGateIT`
Expected: 第一个测试失败（`/api/plaza/posts` 未返回 403：过滤器尚未存在，请求会落到 500/404）。

- [ ] **Step 3: 写 `OnboardingGateFilter.java`**

```java
package com.unilink.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.common.api.ApiResponse;
import com.unilink.common.error.ErrorCode;
import com.unilink.user.service.UserService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;
import java.util.Set;

public class OnboardingGateFilter extends OncePerRequestFilter {

    private static final List<String> ALLOW_PREFIXES = List.of(
            "/api/auth/", "/api/files/", "/uploads/");
    private static final Set<String> ALLOW_EXACT = Set.of(
            "/api/tags",
            "/api/tags/custom",
            "/api/users/me",
            "/api/users/me/profile",
            "/api/users/me/onboarding",
            "/api/users/me/tags",
            "/api/users/me/email",
            "/api/users/me/password",
            "/api/users/me/avatar");

    private final UserService userService;
    private final ObjectMapper objectMapper;

    public OnboardingGateFilter(UserService userService, ObjectMapper objectMapper) {
        this.userService = userService;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.getPrincipal() instanceof AuthUser me && !isAllowed(request.getRequestURI())) {
            if (!userService.isOnboardingDone(me.id())) {
                response.setStatus(ErrorCode.ONBOARDING_REQUIRED.getHttpStatus().value());
                response.setContentType("application/json;charset=UTF-8");
                response.getWriter().write(objectMapper.writeValueAsString(ApiResponse.error(
                        ErrorCode.ONBOARDING_REQUIRED.getCode(), ErrorCode.ONBOARDING_REQUIRED.getMessage())));
                return;
            }
        }
        chain.doFilter(request, response);
    }

    private boolean isAllowed(String path) {
        if (ALLOW_EXACT.contains(path)) {
            return true;
        }
        for (String prefix : ALLOW_PREFIXES) {
            if (path.startsWith(prefix)) {
                return true;
            }
        }
        return false;
    }
}
```

- [ ] **Step 3b: 在 `UserService` 中增加 `isOnboardingDone` 方法（门禁经由 user 模块 service 访问数据，禁止跨模块直接用 UserMapper）**

```java
    public boolean isOnboardingDone(Long userId) {
        User user = userMapper.selectById(userId);
        return user != null && Boolean.TRUE.equals(user.getOnboardingDone());
    }
```

- [ ] **Step 4: 修改 `SecurityConfig.java` 接入门禁（完整替换为以下内容）**

```java
package com.unilink.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.unilink.user.service.UserService;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {

    private final JwtService jwtService;
    private final SessionService sessionService;
    private final RestAuthHandlers restAuthHandlers;
    private final UserService userService;
    private final ObjectMapper objectMapper;

    public SecurityConfig(JwtService jwtService, SessionService sessionService,
                          RestAuthHandlers restAuthHandlers, UserService userService,
                          ObjectMapper objectMapper) {
        this.jwtService = jwtService;
        this.sessionService = sessionService;
        this.restAuthHandlers = restAuthHandlers;
        this.userService = userService;
        this.objectMapper = objectMapper;
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        JwtAuthFilter jwtAuthFilter = new JwtAuthFilter(jwtService, sessionService);
        OnboardingGateFilter onboardingGateFilter = new OnboardingGateFilter(userService, objectMapper);
        http
                .csrf(AbstractHttpConfigurer::disable)
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/api/auth/register", "/api/auth/login").permitAll()
                        .requestMatchers("/uploads/**", "/swagger-ui/**", "/swagger-ui.html", "/v3/api-docs/**").permitAll()
                        .requestMatchers("/ws/**").permitAll()
                        .requestMatchers("/api/admin/**").hasRole("ADMIN")
                        .anyRequest().authenticated())
                .exceptionHandling(eh -> eh
                        .authenticationEntryPoint(restAuthHandlers)
                        .accessDeniedHandler(restAuthHandlers))
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class)
                .addFilterAfter(onboardingGateFilter, JwtAuthFilter.class);
        return http.build();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(List.of("*"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        config.setAllowCredentials(true);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
```

- [ ] **Step 5: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=OnboardingGateIT,AuthFlowIT,SecurityIT`
Expected: 全部通过（`AuthFlowIT` 中的注册/登录/me 均在允许清单内，不受门禁影响）。

- [ ] **Step 6: Commit**

```bash
git add backend/src/main/java/com/unilink/security/OnboardingGateFilter.java backend/src/main/java/com/unilink/security/SecurityConfig.java backend/src/main/java/com/unilink/user/service/UserService.java backend/src/test/java/com/unilink/security/OnboardingGateIT.java
git commit -m "feat(security): 添加新手引导门禁过滤器"
```

---

### Task 10: 用户资料 / 标签 / 引导 / 密码 / 邮箱 API

**Files:**
- Create: `backend/src/main/java/com/unilink/user/dto/{UpdateProfileRequest,UpdateTagsRequest,OnboardingRequest,ChangePasswordRequest,UpdateEmailRequest,CreateTagRequest}.java`
- Create: `backend/src/main/java/com/unilink/user/service/TagService.java`
- Create: `backend/src/main/java/com/unilink/user/controller/TagController.java`
- Modify: `backend/src/main/java/com/unilink/user/service/UserService.java`（完整替换）
- Modify: `backend/src/main/java/com/unilink/user/controller/UserController.java`（完整替换，暂不含头像接口）
- Test: `backend/src/test/java/com/unilink/user/UserFlowIT.java`

- [ ] **Step 1: 写失败测试 `UserFlowIT.java`**

```java
package com.unilink.user;

import com.fasterxml.jackson.databind.JsonNode;
import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class UserFlowIT extends AbstractIntegrationTest {

    private List<Long> presetTagIds(String token, int count) throws Exception {
        MvcResult res = mockMvc.perform(get("/api/tags").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk()).andReturn();
        JsonNode tags = objectMapper.readTree(res.getResponse().getContentAsString()).path("data");
        List<Long> ids = new ArrayList<>();
        for (JsonNode tag : tags) {
            if (tag.path("isPreset").asBoolean()) {
                ids.add(tag.path("id").asLong());
            }
            if (ids.size() == count) {
                break;
            }
        }
        return ids;
    }

    @Test
    void onboarding_requires_3_to_5_tags_and_unlocks_the_gate() throws Exception {
        String token = registerFresh();
        List<Long> two = presetTagIds(token, 2);
        String bad = objectMapper.writeValueAsString(Map.of(
                "tagIds", two, "customTags", List.of(), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(bad))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10008));

        mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value(40301));

        List<Long> three = presetTagIds(token, 3);
        String ok = objectMapper.writeValueAsString(Map.of(
                "tagIds", three, "customTags", List.of("羽毛球搭子"), "currentStatus", "找搭子中"));
        mockMvc.perform(put("/api/users/me/onboarding").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(ok))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.onboardingDone").value(true))
                .andExpect(jsonPath("$.data.profile.currentStatus").value("找搭子中"))
                .andExpect(jsonPath("$.data.profile.tags.length()").value(4));

        int status = mockMvc.perform(get("/api/plaza/posts").header("Authorization", "Bearer " + token))
                .andReturn().getResponse().getStatus();
        org.assertj.core.api.Assertions.assertThat(status).isNotEqualTo(403);
    }

    @Test
    void profile_update_and_sensitive_word_check() throws Exception {
        String token = registerFresh();
        completeOnboarding(token);

        Map<String, Object> dirty = new HashMap<>();
        dirty.put("nickname", "裸聊大神");
        dirty.put("gender", "MALE");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(dirty)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40002));

        Map<String, Object> clean = new HashMap<>();
        clean.put("nickname", "小野");
        clean.put("gender", "FEMALE");
        clean.put("birthday", "2002-05-01");
        clean.put("school", "浙江大学");
        clean.put("majorOrJob", "学生");
        clean.put("city", "杭州");
        clean.put("bio", "喜欢摄影和羽毛球");
        clean.put("currentStatus", "找搭子中");
        mockMvc.perform(put("/api/users/me/profile").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(clean)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.nickname").value("小野"))
                .andExpect(jsonPath("$.data.profile.city").value("杭州"));
    }

    @Test
    void custom_tag_creation_and_tag_count_limits() throws Exception {
        String token = registerFresh();
        mockMvc.perform(post("/api/tags/custom").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("name", "露营"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("露营"))
                .andExpect(jsonPath("$.data.isPreset").value(false));

        completeOnboarding(token);
        List<Long> three = presetTagIds(token, 3);
        String tooFew = objectMapper.writeValueAsString(Map.of(
                "tagIds", three.subList(0, 2), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(tooFew))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10008));
        String fifteen = objectMapper.writeValueAsString(Map.of(
                "tagIds", presetTagIds(token, 15), "customTags", List.of()));
        mockMvc.perform(put("/api/users/me/tags").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON).content(fifteen))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.tags.length()").value(15));
    }

    @Test
    void change_password_and_update_email() throws Exception {
        String username = uniqueUsername();
        String token = registerAndGetToken(username, "Passw0rd1", uniquePhone());
        completeOnboarding(token);

        mockMvc.perform(put("/api/users/me/password").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "oldPassword", "WrongOld1", "newPassword", "Newpass123"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(10007));

        mockMvc.perform(put("/api/users/me/password").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "oldPassword", "Passw0rd1", "newPassword", "Newpass123"))))
                .andExpect(status().isOk());
        String loginBody = objectMapper.writeValueAsString(Map.of(
                "username", username, "password", "Newpass123"));
        mockMvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON).content(loginBody))
                .andExpect(status().isOk());

        String email = "user" + System.nanoTime() % 1_000_000L + "@example.com";
        mockMvc.perform(put("/api/users/me/email").header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("email", email))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.email").value(email));

        String token2 = registerFresh();
        completeOnboarding(token2);
        mockMvc.perform(put("/api/users/me/email").header("Authorization", "Bearer " + token2)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("email", email))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value(10003));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=UserFlowIT`
Expected: 测试失败（`/api/users/me/onboarding`、`/api/tags` 等接口不存在）。

- [ ] **Step 3: 写 6 个请求 DTO**

`backend/src/main/java/com/unilink/user/dto/UpdateProfileRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record UpdateProfileRequest(
        @NotBlank(message = "昵称不能为空")
        @Size(max = 20, message = "昵称不能超过 20 个字")
        String nickname,

        @Pattern(regexp = "MALE|FEMALE|UNKNOWN", message = "性别取值不合法")
        String gender,

        LocalDate birthday,

        @Size(max = 64, message = "学校名称过长")
        String school,

        @Size(max = 64, message = "专业/职业过长")
        String majorOrJob,

        @Size(max = 64, message = "城市名称过长")
        String city,

        @Size(max = 100, message = "个性签名不能超过 100 个字")
        String bio,

        @Size(max = 50, message = "当前状态不能超过 50 个字")
        String currentStatus
) {
}
```

`UpdateTagsRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.NotNull;

import java.util.List;

public record UpdateTagsRequest(
        @NotNull(message = "tagIds 不能为空") List<Long> tagIds,
        List<String> customTags
) {
}
```

`OnboardingRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

public record OnboardingRequest(
        @NotNull(message = "tagIds 不能为空") List<Long> tagIds,
        List<String> customTags,
        @NotBlank(message = "请填写当前状态")
        @Size(max = 50, message = "当前状态不能超过 50 个字")
        String currentStatus
) {
}
```

`ChangePasswordRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record ChangePasswordRequest(
        @NotBlank(message = "请输入旧密码") String oldPassword,

        @NotBlank(message = "请输入新密码")
        @Pattern(regexp = "^(?=.*[A-Za-z])(?=.*\\d).{8,32}$", message = "新密码需为 8-32 位且同时包含字母和数字")
        String newPassword
) {
}
```

`UpdateEmailRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record UpdateEmailRequest(
        @NotBlank(message = "请填写邮箱")
        @Email(message = "邮箱格式不正确")
        String email
) {
}
```

`CreateTagRequest.java`：

```java
package com.unilink.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CreateTagRequest(
        @NotBlank(message = "标签名不能为空")
        @Size(min = 2, max = 10, message = "自定义标签需为 2-10 个字")
        String name
) {
}
```

- [ ] **Step 4: 写 `TagService.java`**

```java
package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.user.dto.TagDto;
import com.unilink.user.entity.Tag;
import com.unilink.user.mapper.TagMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class TagService {

    private final TagMapper tagMapper;
    private final SensitiveWordFilter sensitiveWordFilter;

    public TagService(TagMapper tagMapper, SensitiveWordFilter sensitiveWordFilter) {
        this.tagMapper = tagMapper;
        this.sensitiveWordFilter = sensitiveWordFilter;
    }

    public List<TagDto> list(String keyword) {
        LambdaQueryWrapper<Tag> qw = new LambdaQueryWrapper<>();
        if (keyword != null && !keyword.isBlank()) {
            qw.like(Tag::getName, keyword.strip());
        }
        qw.orderByDesc(Tag::getIsPreset).orderByAsc(Tag::getId);
        return tagMapper.selectList(qw).stream().map(this::toDto).toList();
    }

    public TagDto findOrCreateCustom(Long userId, String rawName) {
        String name = rawName == null ? "" : rawName.strip();
        if (name.length() < 2 || name.length() > 10) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "自定义标签需为 2-10 个字");
        }
        sensitiveWordFilter.check(name);
        Tag existing = tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, name));
        if (existing != null) {
            return toDto(existing);
        }
        Tag tag = new Tag();
        tag.setName(name);
        tag.setCategory("CUSTOM");
        tag.setIsPreset(false);
        tag.setCreatedBy(userId);
        try {
            tagMapper.insert(tag);
        } catch (DuplicateKeyException e) {
            tag = tagMapper.selectOne(new LambdaQueryWrapper<Tag>().eq(Tag::getName, name));
        }
        return toDto(tag);
    }

    public TagDto createCustom(Long userId, String rawName) {
        return findOrCreateCustom(userId, rawName);
    }

    private TagDto toDto(Tag t) {
        return new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset()));
    }
}
```

- [ ] **Step 5: 完整替换 `UserService.java`**

```java
package com.unilink.user.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import com.unilink.common.sensitive.SensitiveWordFilter;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.TagDto;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.entity.UserTag;
import com.unilink.user.mapper.TagMapper;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import com.unilink.user.mapper.UserTagMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;

@Service
public class UserService {

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final UserTagMapper userTagMapper;
    private final TagMapper tagMapper;
    private final TagService tagService;
    private final SensitiveWordFilter sensitiveWordFilter;
    private final PasswordEncoder passwordEncoder;

    public UserService(UserMapper userMapper, UserProfileMapper userProfileMapper,
                       UserTagMapper userTagMapper, TagMapper tagMapper,
                       TagService tagService, SensitiveWordFilter sensitiveWordFilter,
                       PasswordEncoder passwordEncoder) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.userTagMapper = userTagMapper;
        this.tagMapper = tagMapper;
        this.tagService = tagService;
        this.sensitiveWordFilter = sensitiveWordFilter;
        this.passwordEncoder = passwordEncoder;
    }

    public boolean isOnboardingDone(Long userId) {
        User user = userMapper.selectById(userId);
        return user != null && Boolean.TRUE.equals(user.getOnboardingDone());
    }

    public MeResponse getMe(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED);
        }
        return buildMe(user);
    }

    public MeResponse buildMe(User user) {
        UserProfile profile = userProfileMapper.selectById(user.getId());
        List<TagDto> tags = loadTags(user.getId());
        MeResponse.ProfileDto dto;
        if (profile == null) {
            dto = new MeResponse.ProfileDto(user.getId(), user.getUsername(), null, "UNKNOWN",
                    null, null, null, null, null, null, tags);
        } else {
            dto = new MeResponse.ProfileDto(user.getId(), profile.getNickname(), profile.getAvatarUrl(),
                    profile.getGender(), profile.getBirthday(), profile.getSchool(), profile.getMajorOrJob(),
                    profile.getCity(), profile.getBio(), profile.getCurrentStatus(), tags);
        }
        return new MeResponse(user.getId(), user.getUsername(), user.getPhone(), user.getEmail(),
                user.getRole(), Boolean.TRUE.equals(user.getOnboardingDone()), dto);
    }

    public MeResponse updateProfile(Long userId, UpdateProfileRequest req) {
        sensitiveWordFilter.check(req.nickname(), req.bio(), req.currentStatus());
        UserProfile profile = userProfileMapper.selectById(userId);
        if (profile == null) {
            throw new BusinessException(ErrorCode.USER_NOT_FOUND);
        }
        if (req.birthday() != null && req.birthday().isAfter(LocalDate.now())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "生日不能晚于今天");
        }
        String gender = req.gender() == null
                ? (profile.getGender() == null ? "UNKNOWN" : profile.getGender())
                : req.gender();
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId)
                .set(UserProfile::getNickname, req.nickname().strip())
                .set(UserProfile::getGender, gender)
                .set(UserProfile::getBirthday, req.birthday())
                .set(UserProfile::getSchool, trimToNull(req.school()))
                .set(UserProfile::getMajorOrJob, trimToNull(req.majorOrJob()))
                .set(UserProfile::getCity, trimToNull(req.city()))
                .set(UserProfile::getBio, trimToNull(req.bio()))
                .set(UserProfile::getCurrentStatus, trimToNull(req.currentStatus())));
        return getMe(userId);
    }

    @Transactional
    public MeResponse updateTags(Long userId, UpdateTagsRequest req) {
        List<Long> ids = resolveTagIds(userId, req.tagIds(), req.customTags());
        if (ids.size() < 3 || ids.size() > 15) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID);
        }
        replaceTags(userId, ids);
        return getMe(userId);
    }

    @Transactional
    public MeResponse completeOnboarding(Long userId, OnboardingRequest req) {
        sensitiveWordFilter.check(req.currentStatus());
        List<Long> ids = resolveTagIds(userId, req.tagIds(), req.customTags());
        if (ids.size() < 3 || ids.size() > 5) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID, "请选择 3~5 个兴趣标签");
        }
        replaceTags(userId, ids);
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId)
                .set(UserProfile::getCurrentStatus, req.currentStatus().strip()));
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getOnboardingDone, true));
        return getMe(userId);
    }

    public void updatePassword(Long userId, ChangePasswordRequest req) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED);
        }
        if (!passwordEncoder.matches(req.oldPassword(), user.getPasswordHash())) {
            throw new BusinessException(ErrorCode.OLD_PASSWORD_WRONG);
        }
        if (passwordEncoder.matches(req.newPassword(), user.getPasswordHash())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "新密码不能与旧密码相同");
        }
        userMapper.update(null, new LambdaUpdateWrapper<User>()
                .eq(User::getId, userId)
                .set(User::getPasswordHash, passwordEncoder.encode(req.newPassword())));
    }

    public MeResponse updateEmail(Long userId, String email) {
        String normalized = email.strip().toLowerCase();
        Long count = userMapper.selectCount(new LambdaQueryWrapper<User>()
                .eq(User::getEmail, normalized).ne(User::getId, userId));
        if (count != null && count > 0) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }
        try {
            userMapper.update(null, new LambdaUpdateWrapper<User>()
                    .eq(User::getId, userId).set(User::getEmail, normalized));
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.EMAIL_TAKEN);
        }
        return getMe(userId);
    }

    public MeResponse updateAvatar(Long userId, String url) {
        if (url == null || !url.startsWith("/uploads/")) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "头像地址不合法");
        }
        userProfileMapper.update(null, new LambdaUpdateWrapper<UserProfile>()
                .eq(UserProfile::getUserId, userId).set(UserProfile::getAvatarUrl, url));
        return getMe(userId);
    }

    private List<TagDto> loadTags(Long userId) {
        List<UserTag> links = userTagMapper.selectList(
                new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, userId));
        if (links.isEmpty()) {
            return List.of();
        }
        List<Long> ids = links.stream().map(UserTag::getTagId).toList();
        return tagMapper.selectBatchIds(ids).stream()
                .map(t -> new TagDto(t.getId(), t.getName(), t.getCategory(), Boolean.TRUE.equals(t.getIsPreset())))
                .toList();
    }

    private List<Long> resolveTagIds(Long userId, List<Long> tagIds, List<String> customTags) {
        int rawCount = (tagIds == null ? 0 : tagIds.size()) + (customTags == null ? 0 : customTags.size());
        if (rawCount > 30) {
            throw new BusinessException(ErrorCode.TAG_COUNT_INVALID, "一次提交的标签过多");
        }
        LinkedHashSet<Long> ids = new LinkedHashSet<>();
        if (tagIds != null) {
            for (Long id : tagIds) {
                if (id == null) {
                    continue;
                }
                if (tagMapper.selectById(id) == null) {
                    throw new BusinessException(ErrorCode.BAD_REQUEST, "标签不存在");
                }
                ids.add(id);
            }
        }
        if (customTags != null) {
            for (String raw : customTags) {
                if (raw == null || raw.isBlank()) {
                    continue;
                }
                ids.add(tagService.findOrCreateCustom(userId, raw).id());
            }
        }
        return new ArrayList<>(ids);
    }

    private void replaceTags(Long userId, List<Long> tagIds) {
        userTagMapper.delete(new LambdaQueryWrapper<UserTag>().eq(UserTag::getUserId, userId));
        for (Long tagId : tagIds) {
            UserTag link = new UserTag();
            link.setUserId(userId);
            link.setTagId(tagId);
            userTagMapper.insert(link);
        }
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.strip();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
```

- [ ] **Step 6: 完整替换 `UserController.java`（本任务不含头像接口）**

```java
package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.UpdateEmailRequest;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.service.UserService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/me")
    public ApiResponse<MeResponse> me(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(userService.getMe(me.id()));
    }

    @PutMapping("/me/profile")
    public ApiResponse<MeResponse> updateProfile(@AuthenticationPrincipal AuthUser me,
                                                 @Valid @RequestBody UpdateProfileRequest req) {
        return ApiResponse.ok(userService.updateProfile(me.id(), req));
    }

    @PutMapping("/me/onboarding")
    public ApiResponse<MeResponse> completeOnboarding(@AuthenticationPrincipal AuthUser me,
                                                      @Valid @RequestBody OnboardingRequest req) {
        return ApiResponse.ok(userService.completeOnboarding(me.id(), req));
    }

    @PutMapping("/me/tags")
    public ApiResponse<MeResponse> updateTags(@AuthenticationPrincipal AuthUser me,
                                              @Valid @RequestBody UpdateTagsRequest req) {
        return ApiResponse.ok(userService.updateTags(me.id(), req));
    }

    @PutMapping("/me/password")
    public ApiResponse<Void> updatePassword(@AuthenticationPrincipal AuthUser me,
                                            @Valid @RequestBody ChangePasswordRequest req) {
        userService.updatePassword(me.id(), req);
        return ApiResponse.ok();
    }

    @PutMapping("/me/email")
    public ApiResponse<MeResponse> updateEmail(@AuthenticationPrincipal AuthUser me,
                                               @Valid @RequestBody UpdateEmailRequest req) {
        return ApiResponse.ok(userService.updateEmail(me.id(), req.email()));
    }
}
```

- [ ] **Step 7: 写 `TagController.java`**

```java
package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.CreateTagRequest;
import com.unilink.user.dto.TagDto;
import com.unilink.user.service.TagService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/tags")
public class TagController {

    private final TagService tagService;

    public TagController(TagService tagService) {
        this.tagService = tagService;
    }

    @GetMapping
    public ApiResponse<List<TagDto>> list(@RequestParam(required = false) String keyword) {
        return ApiResponse.ok(tagService.list(keyword));
    }

    @PostMapping("/custom")
    public ApiResponse<TagDto> createCustom(@AuthenticationPrincipal AuthUser me,
                                            @Valid @RequestBody CreateTagRequest req) {
        return ApiResponse.ok(tagService.createCustom(me.id(), req.name()));
    }
}
```

- [ ] **Step 8: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=UserFlowIT,AuthFlowIT,OnboardingGateIT`
Expected: 全部通过（`UserFlowIT` 4 个测试）。

- [ ] **Step 9: Commit**

```bash
git add backend/src/main/java/com/unilink/user backend/src/test/java/com/unilink/user/UserFlowIT.java
git commit -m "feat(user): 实现资料、标签、引导、密码与邮箱接口"
```

---

### Task 11: 文件上传 + 头像 + 静态资源映射

**Files:**
- Create: `backend/src/main/java/com/unilink/file/FileStorageService.java`
- Create: `backend/src/main/java/com/unilink/file/LocalFileStorageService.java`
- Create: `backend/src/main/java/com/unilink/file/FileController.java`
- Create: `backend/src/main/java/com/unilink/config/WebConfig.java`
- Modify: `backend/src/main/java/com/unilink/user/controller/UserController.java`（加入头像上传接口，完整替换见下）
- Test: `backend/src/test/java/com/unilink/file/FileUploadIT.java`

- [ ] **Step 1: 写失败测试 `FileUploadIT.java`**

```java
package com.unilink.file;

import com.unilink.AbstractIntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MvcResult;

import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class FileUploadIT extends AbstractIntegrationTest {

    @Value("${unilink.upload.dir}")
    String uploadDir;

    private static final byte[] PNG_BYTES = new byte[]{(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};

    @Test
    void upload_png_returns_url_and_writes_file() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "a.png", "image/png", PNG_BYTES);
        MvcResult res = mockMvc.perform(multipart("/api/files/upload").file(file).param("scene", "avatar")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.url").value(startsWith("/uploads/avatar/")))
                .andReturn();
        String url = objectMapper.readTree(res.getResponse().getContentAsString())
                .path("data").path("url").asText();
        Path stored = Path.of(uploadDir).resolve(url.substring("/uploads/".length()));
        assertThat(Files.exists(stored)).isTrue();
    }

    @Test
    void rejects_non_image_and_extension_mismatch() throws Exception {
        String token = registerFresh();
        MockMultipartFile text = new MockMultipartFile("file", "a.txt", "text/plain", "hi".getBytes());
        mockMvc.perform(multipart("/api/files/upload").file(text)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));

        MockMultipartFile mismatch = new MockMultipartFile("file", "a.exe", "image/png", PNG_BYTES);
        mockMvc.perform(multipart("/api/files/upload").file(mismatch)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value(40000));
    }

    @Test
    void upload_avatar_updates_profile() throws Exception {
        String token = registerFresh();
        MockMultipartFile file = new MockMultipartFile("file", "me.png", "image/png", PNG_BYTES);
        mockMvc.perform(multipart("/api/users/me/avatar").file(file)
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.avatarUrl").value(startsWith("/uploads/avatar/")));

        mockMvc.perform(get("/api/users/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.profile.avatarUrl").value(startsWith("/uploads/avatar/")));
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=FileUploadIT`
Expected: 测试失败（上传接口不存在，返回 401/404/500）。

- [ ] **Step 3: 写 `FileStorageService.java`（接口）**

```java
package com.unilink.file;

import org.springframework.web.multipart.MultipartFile;

public interface FileStorageService {

    /**
     * 保存图片并返回可访问的相对 URL（形如 /uploads/{scene}/{uuid}.{ext}）。
     *
     * @param scene avatar | post | team-cover | chat | misc
     */
    String store(MultipartFile file, String scene);
}
```

- [ ] **Step 4: 写 `LocalFileStorageService.java`**

```java
package com.unilink.file;

import com.unilink.common.error.BusinessException;
import com.unilink.common.error.ErrorCode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class LocalFileStorageService implements FileStorageService {

    private static final Set<String> ALLOWED_TYPES = Set.of(
            "image/jpeg", "image/png", "image/webp", "image/gif");
    private static final Map<String, Set<String>> EXTS_BY_TYPE = Map.of(
            "image/jpeg", Set.of("jpg", "jpeg"),
            "image/png", Set.of("png"),
            "image/webp", Set.of("webp"),
            "image/gif", Set.of("gif"));
    private static final Map<String, String> CANONICAL_EXT = Map.of(
            "image/jpeg", "jpg", "image/png", "png", "image/webp", "webp", "image/gif", "gif");
    private static final Set<String> ALLOWED_SCENES = Set.of(
            "avatar", "post", "team-cover", "chat", "misc");
    private static final long MAX_SIZE = 10L * 1024 * 1024;

    private final Path root;

    public LocalFileStorageService(@Value("${unilink.upload.dir:uploads}") String dir) {
        this.root = Paths.get(dir).toAbsolutePath().normalize();
    }

    @Override
    public String store(MultipartFile file, String scene) {
        String s = (scene == null || scene.isBlank()) ? "misc" : scene.strip();
        if (!ALLOWED_SCENES.contains(s)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "不支持的上传场景");
        }
        if (file == null || file.isEmpty()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件不能为空");
        }
        if (file.getSize() > MAX_SIZE) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "图片不能超过 10MB");
        }
        String type = file.getContentType();
        if (type == null || !ALLOWED_TYPES.contains(type)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "仅支持 jpg/png/webp/gif 图片");
        }
        String original = file.getOriginalFilename();
        String ext = original == null || !original.contains(".")
                ? "" : original.substring(original.lastIndexOf('.') + 1).toLowerCase();
        if (!EXTS_BY_TYPE.get(type).contains(ext)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件扩展名与类型不匹配");
        }
        if (!matchesMagicBytes(file, type)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST, "文件内容与图片类型不匹配");
        }
        String stored = UUID.randomUUID().toString().replace("-", "") + "." + CANONICAL_EXT.get(type);
        try {
            Path dir = root.resolve(s).normalize();
            Files.createDirectories(dir);
            Path target = dir.resolve(stored).normalize();
            if (!target.startsWith(root)) {
                throw new BusinessException(ErrorCode.BAD_REQUEST, "非法路径");
            }
            file.transferTo(target.toFile());
        } catch (IOException e) {
            throw new BusinessException(ErrorCode.INTERNAL_ERROR, "图片保存失败");
        }
        return "/uploads/" + s + "/" + stored;
    }

    private boolean matchesMagicBytes(MultipartFile file, String contentType) {
        try (var in = file.getInputStream()) {
            byte[] header = in.readNBytes(12);
            return switch (contentType) {
                case "image/jpeg" -> header.length >= 3
                        && (header[0] & 0xFF) == 0xFF && (header[1] & 0xFF) == 0xD8 && (header[2] & 0xFF) == 0xFF;
                case "image/png" -> header.length >= 8
                        && (header[0] & 0xFF) == 0x89 && header[1] == 'P' && header[2] == 'N' && header[3] == 'G'
                        && header[4] == 0x0D && header[5] == 0x0A && header[6] == 0x1A && header[7] == 0x0A;
                case "image/gif" -> header.length >= 6
                        && header[0] == 'G' && header[1] == 'I' && header[2] == 'F' && header[3] == '8'
                        && (header[4] == '7' || header[4] == '9') && header[5] == 'a';
                case "image/webp" -> header.length >= 12
                        && header[0] == 'R' && header[1] == 'I' && header[2] == 'F' && header[3] == 'F'
                        && header[8] == 'W' && header[9] == 'E' && header[10] == 'B' && header[11] == 'P';
                default -> false;
            };
        } catch (IOException e) {
            return false;
        }
    }
}
```

- [ ] **Step 5: 写 `FileController.java`**

```java
package com.unilink.file;

import com.unilink.common.api.ApiResponse;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.Map;

@RestController
@RequestMapping("/api/files")
public class FileController {

    private final FileStorageService fileStorageService;

    public FileController(FileStorageService fileStorageService) {
        this.fileStorageService = fileStorageService;
    }

    @PostMapping("/upload")
    public ApiResponse<Map<String, String>> upload(
            @RequestParam("file") MultipartFile file,
            @RequestParam(value = "scene", required = false) String scene) {
        String url = fileStorageService.store(file, scene);
        return ApiResponse.ok(Map.of("url", url));
    }
}
```

- [ ] **Step 6: 写 `WebConfig.java`（静态资源映射 /uploads/**）**

```java
package com.unilink.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.file.Path;
import java.nio.file.Paths;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    @Value("${unilink.upload.dir:uploads}")
    private String uploadDir;

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        String location = Paths.get(uploadDir).toAbsolutePath().normalize().toUri().toString();
        if (!location.endsWith("/")) {
            location += "/";
        }
        registry.addResourceHandler("/uploads/**").addResourceLocations(location);
    }
}
```

- [ ] **Step 7: 完整替换 `UserController.java`（在上一步基础上加入头像接口）**

```java
package com.unilink.user.controller;

import com.unilink.common.api.ApiResponse;
import com.unilink.file.FileStorageService;
import com.unilink.security.AuthUser;
import com.unilink.user.dto.ChangePasswordRequest;
import com.unilink.user.dto.MeResponse;
import com.unilink.user.dto.OnboardingRequest;
import com.unilink.user.dto.UpdateEmailRequest;
import com.unilink.user.dto.UpdateProfileRequest;
import com.unilink.user.dto.UpdateTagsRequest;
import com.unilink.user.service.UserService;
import jakarta.validation.Valid;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;
    private final FileStorageService fileStorageService;

    public UserController(UserService userService, FileStorageService fileStorageService) {
        this.userService = userService;
        this.fileStorageService = fileStorageService;
    }

    @GetMapping("/me")
    public ApiResponse<MeResponse> me(@AuthenticationPrincipal AuthUser me) {
        return ApiResponse.ok(userService.getMe(me.id()));
    }

    @PutMapping("/me/profile")
    public ApiResponse<MeResponse> updateProfile(@AuthenticationPrincipal AuthUser me,
                                                 @Valid @RequestBody UpdateProfileRequest req) {
        return ApiResponse.ok(userService.updateProfile(me.id(), req));
    }

    @PutMapping("/me/onboarding")
    public ApiResponse<MeResponse> completeOnboarding(@AuthenticationPrincipal AuthUser me,
                                                      @Valid @RequestBody OnboardingRequest req) {
        return ApiResponse.ok(userService.completeOnboarding(me.id(), req));
    }

    @PutMapping("/me/tags")
    public ApiResponse<MeResponse> updateTags(@AuthenticationPrincipal AuthUser me,
                                              @Valid @RequestBody UpdateTagsRequest req) {
        return ApiResponse.ok(userService.updateTags(me.id(), req));
    }

    @PutMapping("/me/password")
    public ApiResponse<Void> updatePassword(@AuthenticationPrincipal AuthUser me,
                                            @Valid @RequestBody ChangePasswordRequest req) {
        userService.updatePassword(me.id(), req);
        return ApiResponse.ok();
    }

    @PutMapping("/me/email")
    public ApiResponse<MeResponse> updateEmail(@AuthenticationPrincipal AuthUser me,
                                               @Valid @RequestBody UpdateEmailRequest req) {
        return ApiResponse.ok(userService.updateEmail(me.id(), req.email()));
    }

    @PostMapping(value = "/me/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<MeResponse> updateAvatar(@AuthenticationPrincipal AuthUser me,
                                                @RequestParam("file") MultipartFile file) {
        String url = fileStorageService.store(file, "avatar");
        return ApiResponse.ok(userService.updateAvatar(me.id(), url));
    }
}
```

- [ ] **Step 8: 运行测试确认通过**

Run: `cd backend && ./mvnw.cmd test -Dtest=FileUploadIT,UserFlowIT`
Expected: 全部通过。

- [ ] **Step 9: Commit**

```bash
git add backend/src/main/java/com/unilink/file backend/src/main/java/com/unilink/config/WebConfig.java backend/src/main/java/com/unilink/user/controller/UserController.java backend/src/test/java/com/unilink/file/FileUploadIT.java
git commit -m "feat(file): 实现图片上传、头像接口与静态资源映射"
```

---

### Task 12: 管理员种子 + Swagger + README + 冒烟

**Files:**
- Create: `backend/src/main/java/com/unilink/config/AdminInitializer.java`
- Create: `backend/src/main/java/com/unilink/config/OpenApiConfig.java`
- Create: `backend/README.md`
- Test: `backend/src/test/java/com/unilink/config/AdminInitializerIT.java`

- [ ] **Step 1: 写失败测试 `AdminInitializerIT.java`**

```java
package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.AbstractIntegrationTest;
import com.unilink.user.entity.User;
import com.unilink.user.mapper.UserMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import static org.assertj.core.api.Assertions.assertThat;

class AdminInitializerIT extends AbstractIntegrationTest {

    @Autowired
    UserMapper userMapper;

    @Test
    void seeds_an_admin_account() {
        User admin = userMapper.selectOne(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        assertThat(admin).isNotNull();
        assertThat(admin.getUsername()).isEqualTo("admin");
        assertThat(admin.getOnboardingDone()).isTrue();
        assertThat(admin.getStatus()).isEqualTo("ACTIVE");
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd backend && ./mvnw.cmd test -Dtest=AdminInitializerIT`
Expected: 断言失败（ADMIN 用户不存在）。

- [ ] **Step 3: 写 `AdminInitializer.java`**

```java
package com.unilink.config;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.unilink.user.entity.User;
import com.unilink.user.entity.UserProfile;
import com.unilink.user.mapper.UserMapper;
import com.unilink.user.mapper.UserProfileMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class AdminInitializer implements ApplicationRunner {

    private final UserMapper userMapper;
    private final UserProfileMapper userProfileMapper;
    private final PasswordEncoder passwordEncoder;

    @Value("${unilink.admin.username:admin}")
    private String adminUsername;

    @Value("${unilink.admin.password:Admin@123456}")
    private String adminPassword;

    public AdminInitializer(UserMapper userMapper, UserProfileMapper userProfileMapper,
                            PasswordEncoder passwordEncoder) {
        this.userMapper = userMapper;
        this.userProfileMapper = userProfileMapper;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        Long count = userMapper.selectCount(new LambdaQueryWrapper<User>().eq(User::getRole, "ADMIN"));
        if (count != null && count > 0) {
            return;
        }
        User admin = new User();
        admin.setUsername(adminUsername);
        admin.setPasswordHash(passwordEncoder.encode(adminPassword));
        admin.setPhone("admin");
        admin.setRole("ADMIN");
        admin.setStatus("ACTIVE");
        admin.setOnboardingDone(true);
        userMapper.insert(admin);

        UserProfile profile = new UserProfile();
        profile.setUserId(admin.getId());
        profile.setNickname("管理员");
        profile.setGender("UNKNOWN");
        userProfileMapper.insert(profile);
    }
}
```

- [ ] **Step 4: 写 `OpenApiConfig.java`**

```java
package com.unilink.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI uniLinkOpenAPI() {
        return new OpenAPI()
                .info(new Info().title("UniLink API").version("v1").description("UniLink 陌生人交友平台后端接口"))
                .components(new Components().addSecuritySchemes("bearerAuth",
                        new SecurityScheme().type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
                .addSecurityItem(new SecurityRequirement().addList("bearerAuth"));
    }
}
```

- [ ] **Step 5: 写 `backend/README.md`**

```markdown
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
```

- [ ] **Step 6: 全量测试**

Run: `cd backend && ./mvnw.cmd test`
Expected: 所有测试通过（`BUILD SUCCESS`，0 failures、0 errors）。

- [ ] **Step 7: 手工冒烟（真实运行）**

Run: 确认本地 MySQL 与 Redis 在运行后，另开终端执行 `cd backend && ./mvnw.cmd spring-boot:run`，等待启动完成后执行：

```bash
curl -s -X POST http://localhost:8080/api/auth/register -H "Content-Type: application/json" \
  -d '{"username":"demo_user","password":"Passw0rd1","phone":"13800000001"}'
# 期望：{"code":0,...,"data":{"token":"...","user":{...,"onboardingDone":false,...}}}

curl -s http://localhost:8080/api/auth/me -H "Authorization: Bearer <上一步返回的token>"
# 期望：code 0，username=demo_user

curl -s "http://localhost:8080/api/tags" -H "Authorization: Bearer <TOKEN>"
# 期望：code 0，data 为 28 个预设标签（id 1..28）

curl -s -X PUT http://localhost:8080/api/users/me/onboarding -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"tagIds":[1,2,3],"customTags":["羽毛球搭子"],"currentStatus":"找搭子中"}'
# 期望：code 0，onboardingDone=true，profile.tags 数量 4

curl -s -X POST http://localhost:8080/api/auth/login -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"Admin@123456"}'
# 期望：code 0，data.user.role=ADMIN
```

- [ ] **Step 8: Commit**

```bash
git add backend/src/main/java/com/unilink/config/AdminInitializer.java backend/src/main/java/com/unilink/config/OpenApiConfig.java backend/src/test/java/com/unilink/config/AdminInitializerIT.java backend/README.md
git commit -m "chore(backend): 初始化管理员账号、OpenAPI 配置与 README"
```

---

## Phase 1 完成定义（逐项核对）

- [ ] 确认本地 MySQL/Redis 运行后，`cd backend && ./mvnw.cmd spring-boot:run` 正常启动
- [ ] `cd backend && ./mvnw.cmd test` 全部通过（FlywaySchemaIT / GlobalExceptionHandlerTest / UserMapperIT / JwtServiceTest / SecurityIT / AuthFlowIT / SensitiveWordFilterTest / OnboardingGateIT / UserFlowIT / FileUploadIT / AdminInitializerIT）
- [ ] 手工冒烟 5 条 curl 结果与期望一致；`http://localhost:8080/swagger-ui.html` 可打开
- [ ] 全部 12 个任务已提交（`git log --oneline` 可见 12 条对应提交）
- [ ] 未提交 `backend/target/`、`backend/uploads/`

## 与 spec 的对照说明

- spec §5 表结构与 `V1__init_schema.sql` 一致（23 张表）；`conversation_members` 已含 `history_from_message_id`、`stranger_msg_count`。
- 管理员种子按 spec §6.10 要求由启动初始化器创建（`AdminInitializer` 在该账号不存在时创建 `admin`，幂等）。
- 敏感词词库为可配置的 `sensitive-words.txt`，Phase 1 接入资料/标签/状态字段（后续阶段的动态、评论、队伍在 Phase 2/3 接入同一过滤器）。
- `RateLimiter`（通用限流器）与其余错误码在 Phase 2 首次使用时一并实现（登录失败锁定已在 AuthService 内实现）。

## 执行方式（writing-plans 交接）

计划完成并存档于 `docs/superpowers/plans/2026-12-18-unilink-phase1-backend-foundation-auth.md`。执行时二选一：

1. **Subagent-Driven（推荐）**：每个任务派发独立子代理执行，任务间由主会话审查（使用 `superpowers:subagent-driven-development`）
2. **Inline Execution**：在当前会话中按 `superpowers:executing-plans` 批量执行并设置检查点

---

## 附录：实施期评审修订记录（Phase 1 已落库）

以下修订在逐任务两阶段审查中落地，均已提交并跑通测试（当前 52 个测试全绿）：

1. **T2/T3 测试运行与隔离**：pom 增加 maven-surefire-plugin 包含 `**/*Test.java` 与 `**/*IT.java`；`application-test.yml` 迁至 `src/test/resources/` 且 Redis 使用 db 1（`database: 1`）；`TestFlywayConfig` 在测试上下文启动执行 Flyway clean+migrate；`AbstractIntegrationTest` 每测试前 flushDb。
2. **T4 异常映射**：`GlobalExceptionHandler` 增补 NoResourceFoundException→404、HttpRequestMethodNotSupportedException→405（新增 `METHOD_NOT_ALLOWED(40500)`）、缺失参数/类型不匹配→400、ConstraintViolationException→400、Multipart 异常→400；`BusinessException` 空/空白 message 回退默认文案。
3. **T6 会话吊销**：`SessionService` 改为「会话版本号」方案（`session:{sid} = userId:version`，`user:session-ver:{userId}` 递增使旧会话全部失效，撤销单会话仅删 key）；`JwtParser` 复用；新增 `SessionServiceIT`（4 个用例）。
4. **T7 登录锁定**：失败计数 key 统一 `strip().toLowerCase(Locale.ROOT)`，Lua 脚本原子 INCR+EXPIRE，缺失用户执行 dummy bcrypt 对齐耗时，last_active_at 目标化更新，`LoginRequest` 增加长度上限，密码 72 字节上限校验；新增大小写/空白变体锁定测试。
5. **T9 引导门禁**：门禁通过 `UserService.isOnboardingDone` 访问用户数据（不再直接注入 UserMapper），缺失用户 fail-closed；`OnboardingGateIT` 3 个用例（拦截 `/api/plaza/posts` 与 `/api/tags/1/users`、放行 `/api/auth/me` `/api/users/me` `/api/auth/logout`、引导后放行——当前期望 404/40400，**Phase 2 实现 `/api/plaza/posts` 后需改为 200/0**）。
6. **T10 用户 API**：`PasswordEncoder` 从 SecurityConfig 拆到独立 `PasswordConfig`；`updateProfile` 采用全量替换语义（gender 缺省 → UNKNOWN，UTC 日期校验）；`completeOnboarding` 禁止重复提交；`TagService` 依赖冲突改用 REQUIRES_NEW 回查；增加邮箱长度上限、`Locale.ROOT` 小写化；`UserFlowIT` 10 个用例。
7. **T11 文件**：追加 Multipart 异常 400 映射；`FileUploadIT` 6 个用例（含静态资源访问、目录穿越拦截、魔数不匹配、缺文件、非法场景）。
8. **T12 管理员种子**：`AdminInitializer` 仅委托 `UserService.seedAdminIfMissing`（用户名被普通用户占用时告警跳过、并发 DuplicateKey 告警跳过、ADMIN_PASSWORD 不一致告警不覆盖）；`AdminInitializerIT` 3 个用例。
9. **最终整仓评审修复**：登录用户名 `strip()` 后再查库与计数（修复 MySQL PAD SPACE 导致的 `"admin "` 锁定绕过）；`auth` 模块与 `AdminInitializer` 全部改经 `UserService` 访问用户数据（无跨模块 Mapper 访问）；`RegisterRequest` 邮箱长度上限；CORS `allowCredentials(false)`；数据源配置 `${DB_URL/DB_USERNAME/DB_PASSWORD:默认}`；新增空白变体锁定与魔数不匹配测试。
10. **环境适配**：本地使用 MySQL 8 服务（unilink/unilink_test）+ 本地 Redis 3.2.100（db1 供测试），Docker 非必需（docker-compose.yml 保留）。

当前状态：Phase 1 完成定义全部满足（启动正常、52 个测试全绿、手工 curl 冒烟 5 项通过、Swagger 可访问）；所有提交为中文 commit message 且未推送到远端（等用户决定）。

