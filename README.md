<div align="center">

<img src="docs/assets/readme/banner.png" alt="UniLink · 日光会客厅" width="100%" />

<br />

<img src="docs/assets/readme/logo.png" alt="UniLink Logo" width="72" />

<h3>UniLink · 日光会客厅</h3>
<p><strong>面向全年龄段的陌生人社交全栈平台</strong></p>
<p>采用公共“广场 / 会客厅”模式，通过资料卡广场、动态流、同频推荐与组队活动，<br />让用户在无需预先知道联系方式的前提下，自然而安全地遇见同频的人。</p>

<p>
  <img src="https://img.shields.io/badge/Spring_Boot-3.3.5-2348D8?style=flat-square&logo=springboot&logoColor=white" alt="Spring Boot 3.3.5" />
  <img src="https://img.shields.io/badge/Java-17-17223B?style=flat-square&logo=openjdk&logoColor=white" alt="Java 17" />
  <img src="https://img.shields.io/badge/Flutter-App_%26_Web-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/MyBatis--Plus-3.5.7-2348D8?style=flat-square" alt="MyBatis-Plus 3.5.7" />
  <img src="https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white" alt="MySQL 8" />
  <img src="https://img.shields.io/badge/Redis-7_%2B_Redisson_3.37-DC382D?style=flat-square&logo=redis&logoColor=white" alt="Redis & Redisson" />
  <img src="https://img.shields.io/badge/WebSocket-Native_JSON-FFD34E?style=flat-square&labelColor=17223B" alt="WebSocket" />
  <img src="https://img.shields.io/badge/OpenAPI-3.0-8BA888?style=flat-square&logo=openapiinitiative&logoColor=white" alt="OpenAPI 3.0" />
  <img src="https://img.shields.io/badge/Tests-142_Passed-2EA44F?style=flat-square" alt="Tests 142 Passed" />
</p>

<p>
  <strong>简体中文</strong> · <em>English (Coming Soon)</em>
</p>

<p>
  <a href="#-特色功能">特色功能</a> ·
  <a href="#-产品全景">产品全景</a> ·
  <a href="#-界面预览">界面预览</a> ·
  <a href="#-核心功能">核心功能</a> ·
  <a href="#-web-管理后台">管理后台</a> ·
  <a href="#-系统架构">系统架构</a> ·
  <a href="#-工程亮点">工程亮点</a> ·
  <a href="#-快速开始">快速开始</a> ·
  <a href="#-文档索引">文档索引</a>
</p>

<br />

<a href="https://zhangzb040630.github.io/UniLink-Social-App/">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/unilink-ui-product-animation-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/unilink-ui-product-animation.svg" />
    <img src="docs/assets/unilink-ui-product-animation.svg" alt="UniLink · 日光会客厅 60fps 矢量产品演示动画" width="100%" />
  </picture>
</a>
<br />
<sub>
  <strong>60fps 矢量动画（SVG · 自动适配亮/暗模式 · 支持 <code>prefers-reduced-motion</code>）</strong><br />
  <a href="https://zhangzb040630.github.io/UniLink-Social-App/">在线交互版（GitHub Pages）</a> ·
  <a href="docs/assets/unilink-ui-product-animation.html">本地 HTML 原画</a> ·
  <a href="docs/assets/unilink-ui-product-animation.svg">亮色 SVG</a> ·
  <a href="docs/assets/unilink-ui-product-animation-dark.svg">暗色 SVG</a>
</sub>

</div>

---

## 📌 项目概览

**UniLink · 日光会客厅** 是一套从产品规格、信息架构、视觉设计到前后端全栈落地的陌生人社交平台，同一仓库内包含 **3 个独立工程**：Flutter 移动端 App、Flutter Web 管理后台与 Spring Boot 3 模块化单体后端。

| 维度 | 规模与指标 |
| :--- | :--- |
| 📱 **移动端 App** (`unilink-app-code`) | **36 屏** 完整 UI · 亮 / 暗「日光会客厅」双主题 · Riverpod + Dio + 原生 WebSocket |
| 🖥️ **Web 管理后台** (`unilink-admin-code`) | **7 屏** 独立控制台 · 常驻侧栏壳层 · `ROLE_ADMIN` 隔离鉴权 |
| ⚙️ **模块化单体后端** (`backend`) | **12 个业务模块** · **18 个控制器** · RESTful + 原生 WebSocket `/ws` |
| 🗄️ **关系型数据模型** (`Flyway`) | **23 张 MySQL 8 表**（`utf8mb4` · 版本化迁移 · 全链路 UTC） |
| ⚡ **缓存、状态与并发控制** | Redis 7 + **Redisson 3.37** Watchdog 分布式锁 · 多级缓存与限流 |
| 🧪 **自动化测试覆盖** | 后端 **97** + App **39** + 管理后台 **6** = **142 项通过** + 3 段 Live E2E 冒烟 |

> **所有展示截图均由真实运行的 Flutter App / Web 管理后台直连本地 Spring Boot + MySQL + Redis 渲染截取。**

---

## 🖼️ 产品全景

> 自动适配 GitHub **亮色 / 暗色** 外观模式——切换主题即可在「日光会客厅」与「夜间会客厅」之间一键切换。

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/unilink-ui-product-showcase-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/unilink-ui-product-showcase.png" />
    <img src="docs/assets/unilink-ui-product-showcase.png" alt="UniLink · 日光会客厅 UI 产品全景图" width="100%" />
  </picture>
  <br />
  <sub><strong>UI 产品全景图（1920×1080 亮/暗双版）</strong> · 基于真实 Flutter App 与 Web 管理后台运行截图排版合成</sub>
</div>

---

## 🌟 特色功能

<table>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/app_plaza_profiles.jpg" width="46%" alt="亮色广场" />
        &nbsp;
        <img src="docs/assets/readme/screens/dark_plaza_profiles.jpg" width="46%" alt="暗色广场" />
      </div>
      <h4>☀️ / 🌙 「日光会客厅」亮暗双主题</h4>
      暖米白纸感 + 和纸胶带便签卡的白天模式，与柔和不刺眼的深海蓝夜色模式完整覆盖全部 36 屏，支持在「我的」页一键切换光线，并自动适配系统主题。
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/app_recommend.jpg" width="46%" alt="亮色推荐" />
        &nbsp;
        <img src="docs/assets/readme/screens/dark_recommend.jpg" width="46%" alt="暗色推荐" />
      </div>
      <h4>🧭 可解释的同频推荐引擎</h4>
      拒绝黑盒匹配：基于兴趣标签 Jaccard 相似度 + 同校 / 同城 / 同职业 / 相近维度评分，直接向用户展示“为什么推荐给你”的具体理由，自动过滤已好友与拉黑对象。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/app_chat.jpg" width="46%" alt="实时私聊" />
        &nbsp;
        <img src="docs/assets/readme/screens/app_group_chat.jpg" width="46%" alt="队伍群聊" />
      </div>
      <h4>💬 陌生人破冰额度 &amp; 实时双端聊天</h4>
      陌生人私聊每方最多 <strong>3 条、单条 ≤30 字、禁发图片</strong>，防骚扰更安心；成为好友或加入队伍后解锁无限畅聊与图片消息，WS 断线自动复用同一 <code>clientMsgId</code> 走 HTTP 幂等降级。
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/app_team_detail.jpg" width="46%" alt="队伍详情" />
        &nbsp;
        <img src="docs/assets/readme/screens/app_teams.jpg" width="46%" alt="队伍列表" />
      </div>
      <h4>🏕️ 组队全生命周期 &amp; 并发防超员</h4>
      支持自由加入、答题审核、密码入队三种模式；入队即自动同步群聊，队长可发布公告、审批申请与移出成员。底层采用 Redisson Watchdog 分布式锁 + 事务外加锁，杜绝超员竞态。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/app_post_detail.jpg" width="46%" alt="动态详情" />
        &nbsp;
        <img src="docs/assets/readme/screens/app_profile.jpg" width="46%" alt="个人主页" />
      </div>
      <h4>📸 四档可见性动态 &amp; 纯 dart:ui 图片裁剪</h4>
      支持公开 / 仅好友 / 指定好友 / 私密四档可见性与过期时间、最多 9 图与二级评论回复；内置纯 <code>dart:ui</code> 裁剪器（头像 1:1 / 封面 16:9 / 多比例配图），服务端四重魔数校验保障上传安全。
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/screens/admin_reports.jpg" width="94%" alt="管理后台举报管理" />
      </div>
      <br />
      <h4>🛡️ 独立治理控制台 &amp; 封禁联动</h4>
      与 App 主站隔离鉴权的 Flutter Web 管理后台（<code>ROLE_ADMIN</code>），实时处理举报闭环，支持封禁用户即时踢下线、下架违规动态、解散违规队伍与清理自定义标签。
    </td>
  </tr>
</table>

---

## 📱 界面预览

> 💡 自动适配 GitHub **亮色 / 暗色** 外观模式——切换你的 GitHub 主题即可体验「日光会客厅」的白天与夜晚。

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/hero-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/readme/hero-light.png" />
    <img src="docs/assets/readme/hero-light.png" alt="UniLink App 亮暗双主题核心页面预览" width="100%" />
  </picture>
  <br />
  <sub>从左至右：智能推荐 · 动态广场 · 资料卡广场 · 组队活动 · 实时消息</sub>
</div>

<br />

### 核心场景精选

<table>
  <tr>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_login.jpg" width="100%" alt="登录页" /><br />
      <sub><strong>登录页</strong><br />账号 / 昵称解耦</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_post_detail.jpg" width="100%" alt="动态详情" /><br />
      <sub><strong>动态详情</strong><br />多图与二级回复</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_chat.jpg" width="100%" alt="实时私聊" /><br />
      <sub><strong>实时私聊</strong><br />WS 推送与幂等重发</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_group_chat.jpg" width="100%" alt="队伍群聊" /><br />
      <sub><strong>队伍群聊</strong><br />队长公告与实时同步</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_profile.jpg" width="100%" alt="个人主页" /><br />
      <sub><strong>个人主页</strong><br />自定义封面与状态</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_notifications.jpg" width="100%" alt="通知中心" /><br />
      <sub><strong>通知中心</strong><br />14 类互动即时触达</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/app_team_detail.jpg" width="100%" alt="队伍详情" /><br />
      <sub><strong>队伍详情</strong><br />审批 / 公告 / 成员管理</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/screens/dark_me.jpg" width="100%" alt="我的 · 暗色主题" /><br />
      <sub><strong>我的 · 暗色主题</strong><br />一键切换光线</sub>
    </td>
  </tr>
</table>

<details>
<summary><strong>📂 展开查看更多 App 实拍截图（资料卡 / 动态流 / 推荐 / 队伍 / 消息 / 我的）</strong></summary>
<br />
<table>
  <tr>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_plaza_profiles.jpg" width="100%" /><br /><sub>资料卡广场（亮色）</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/dark_plaza_profiles.jpg" width="100%" /><br /><sub>资料卡广场（暗色）</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_recommend.jpg" width="100%" /><br /><sub>智能推荐（亮色）</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/dark_recommend.jpg" width="100%" /><br /><sub>智能推荐（暗色）</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_plaza_feed.jpg" width="100%" /><br /><sub>动态广场</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_teams.jpg" width="100%" /><br /><sub>队伍列表</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_messages.jpg" width="100%" /><br /><sub>会话列表</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/screens/app_me.jpg" width="100%" /><br /><sub>我的会客厅</sub></td>
  </tr>
</table>
</details>

---

## ✨ 核心功能

<table>
  <tr>
    <td width="50%" valign="top">
      <h4>广场与发现</h4>
      支持「逛资料卡」与「看动态」双视图。可按兴趣标签、性别、年龄段、城市、学校/职业组合筛选；好友关系状态（已是好友 / 待通过 / 可添加）全应用实时同步，展示在线状态。
    </td>
    <td width="50%" valign="top">
      <h4>动态与互动</h4>
      发布图文动态（最多 9 图、支持纯 `dart:ui` 多比例裁剪），支持四档可见性（公开 / 仅好友 / 指定好友 / 私密）与过期时间；完整支持点赞、收藏、一级评论与二级回复。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>同频推荐与搜索</h4>
      结合兴趣标签 Jaccard 相似度与同校、同城、职业、年龄加成计算匹配度并生成可解释推荐理由；提供用户 / 队伍 / 标签三 Tab 防抖搜索与标签聚合用户列表。
    </td>
    <td width="50%" valign="top">
      <h4>组队活动与群聊</h4>
      支持公开/私密队伍与三种加入方式（自由加入 / 答题审核 / 密码加入）。入队即自动同步群聊，支持队长公告、审批、移出成员、解散（群聊转只读），活动过期 3 天后自动隐藏。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>实时私聊与防骚扰</h4>
      基于原生 WebSocket `/ws` 实现毫秒级收发与断线自动降级。内置陌生人破冰额度（每方最多 3 条、单条 ≤30 字、仅文本），成为好友后解锁无限畅聊与图片发送。
    </td>
    <td width="50%" valign="top">
      <h4>14 类站内通知</h4>
      完整覆盖好友申请及结果、入队申请及结果、移出/解散、动态点赞/评论/回复/收藏、队伍点赞/收藏。在线走 WS 实时推送，离线入库汇总至消息角标，支持单条/全部已读与一键跳转。
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>账号安全与治理</h4>
      登录账号与展示昵称彻底解耦（注册自动生成随机昵称）；登录失败 5 次自动锁定 10 分钟；支持双向拉黑、敏感词过滤、操作限流以及用户/动态/评论/队伍四类举报。
    </td>
    <td width="50%" valign="top">
      <h4>独立管理控制台</h4>
      Flutter Web 管理后台与 App 主站隔离鉴权，实时查看平台核心指标，闭环处理举报（驳回 / 删内容 / 封禁联动 / 解散队伍），并支持用户、动态、队伍及自定义标签治理。
    </td>
  </tr>
</table>

---

## 🖥️ Web 管理后台

独立的 Flutter Web 运营与审核控制台（`unilink-admin-code`），采用常驻侧栏与零闪烁页面切换，仅限 `ADMIN` 角色访问。

<div align="center">
  <img src="docs/assets/readme/admin-showcase.png" alt="UniLink Web 管理后台概览" width="100%" />
</div>

<details>
<summary><strong>📂 展开查看管理后台全部其余 6 屏（登录 / 举报 / 用户 / 动态 / 队伍 / 标签）</strong></summary>
<br />
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_login.jpg" width="100%" /><br /><sub>管理员登录（ROLE_ADMIN 隔离校验）</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_reports.jpg" width="100%" /><br /><sub>举报管理（未处理角标实时同步）</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_users.jpg" width="100%" /><br /><sub>用户管理（封禁即时踢下线联动）</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_posts.jpg" width="100%" /><br /><sub>动态管理（下架后 App 端立即不可见）</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_teams.jpg" width="100%" /><br /><sub>队伍管理（解散并通知全部成员）</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/screens/admin_tags.jpg" width="100%" /><br /><sub>标签管理（自定义标签清理级联解绑）</sub></td>
  </tr>
</table>
</details>

---

## 🏗️ 系统架构

后端采用**强边界模块化单体架构**：12 个业务模块按领域拆包，模块内固定 `controller / service / dto / entity / mapper`，**跨模块仅允许调用目标模块的 `service` 接口**，兼顾早期开发效率与未来服务拆分弹性。

<div align="center">
  <img src="docs/assets/diagrams/system-architecture.svg" alt="UniLink 分层系统架构图" width="100%" />
</div>

> 📐 原始可编辑矢量架构图、功能结构图、完整 ER 图与业务流程图见 `docs/diagrams/*.drawio`。

### 关键链路时序

#### 1. 并发入队与分布式锁（防超员 / 防重复申请）

分布式锁在 **数据库事务之外** 获取，业务写入放在 `TransactionTemplate` 内，**确保事务完全提交后再释放锁**；锁异常直接拒绝请求，杜绝“放行即超员”。

<div align="center">
  <img src="docs/assets/diagrams/team-concurrency-seq.svg" alt="并发入队与分布式锁时序图" width="100%" />
</div>

#### 2. 实时消息与断线幂等降级

<div align="center">
  <img src="docs/assets/diagrams/realtime-chat-fallback-seq.svg" alt="实时消息与断线幂等降级时序图" width="100%" />
</div>

### 核心数据模型（23 张表按域概览）

<div align="center">
  <img src="docs/assets/diagrams/er-domain-overview.svg" alt="核心数据模型 23 张表按业务域概览" width="100%" />
</div>

---

## ⚙️ 工程亮点

- **🔒 Redisson Watchdog 并发安全**：使用 Redisson `3.37.0`（显式配置 RESP2 兼容旧版 Redis）保护 `lock:team:{id}` 与 `lock:team-apply:{teamId}:{userId}`；严格遵守“**事务外加锁、事务内提交、提交后释放**”，锁异常 fail-closed。
- **⏱️ 全链路 UTC 时间基准**：Java 统一 `LocalDateTime.now(ZoneOffset.UTC)`，JDBC URL 强制 `connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true`，SQL 统一 `UTC_TIMESTAMP()`，**代码库 0 处 `NOW()`**。
- **🛡️ 防探测与精确白名单鉴权**：越权或不可见资源统一返回 **404** 语义避免枚举泄露，明确权限不足才返回 **403**；`OnboardingGateFilter` 对未完成引导用户采用**精确路径白名单**（避免前缀误放行越权接口）。
- **🖼️ 图片上传四重校验与客户端裁剪**：服务端同时校验 **场景白名单 × 大小（≤10MB）× 扩展名 × `Content-Type` × 文件头魔数**，UUID 重命名落盘并校验路径防穿越；客户端内置纯 `dart:ui` 图片裁剪弹窗（头像 `1:1` 圆形 / 封面 `16:9` / 配图多比例）。
- **⚡ 分层 Redis Key 与缓存治理**：

| Key 模式 | 用途 | 策略 |
| :--- | :--- | :--- |
| `session:{sid}` | 登录会话状态，支持即时踢下线与封禁失效 | 随 JWT 过期 |
| `ws:online:{userId}` | 在线状态批量 `MGET` 查询 | WS 心跳续期 |
| `feed:posts:ver` / `uver:{uid}` / `p1:*` | 动态流首页缓存 + 计数叠加与版本号失效 | 30s 短缓存 + 版本号驱逐 |
| `post:stats:{postId}` | 点赞/评论/收藏计数缓存 | 变更同步更新 |
| `tags:all` / `admin:overview` | 全局标签库与管理后台概览聚合缓存 | 写操作主动失效 |
| `rec:{userId}` | 同频推荐结果缓存 | TTL 5 分钟 |
| `login:fail:{username}` | 登录失败计数（5 次锁定 10 分钟） | 滑动过期 |
| `limit:{scope}:{uid}:{date}` / `limit:ws-msg:{uid}` | 发帖/评论/好友申请日限流与 WS 消息频控 | UTC 日桶 / 固定窗口 |
| `lock:team:{id}` / `lock:team-apply:{tid}:{uid}` | 入队并发与重复申请分布式锁 | Watchdog 30s 自动续期 |

- **📐 统一响应契约与错误码分段**：

  ```json
  { "code": 0, "message": "ok", "data": { "list": [], "total": 0, "page": 1, "pageSize": 20 } }
  ```

  | 分段 | 模块 | 典型错误码 |
  | :--- | :--- | :--- |
  | `400xx` / `401xx` / `403xx` / `404xx` / `429xx` | 通用与网关 | 参数校验 / 敏感词 / 未登录 / 需完成引导 / 资源不存在 / 限流 |
  | `100xx` | `auth / user` | 账号/手机号/邮箱占用、失败锁定、封禁、标签数量越界 |
  | `200xx` | `friend` | 已是好友、重复申请、拉黑拦截、好友上限 |
  | `300xx` | `post` | 动态不可见（HTTP 404 防探测）、无权操作、日限额 |
  | `410xx` | `team` | 满员、已结束、已解散、密码错误、非队长操作 |
  | `500xx` | `chat` | 陌生人 3 条额度上限、消息超长、禁发图片、群聊只读 |
  | `600xx` | `moderation / admin` | 重复举报、已处理、禁止封禁管理员 |

---

## 🧠 推荐算法与业务规则

| 能力 | 规则说明 |
| :--- | :--- |
| **同频推荐评分** | 标签 Jaccard 相似度 `round(100 × \|A ∩ B\| / \|A ∪ B\|)` + 同校 `+20` + 同城 `+10` + 同职业/专业 `+10` + 年龄差 ≤3 岁 `+5`；自动排除已好友、拉黑与申请中用户，生成可解释推荐理由 |
| **陌生人破冰额度** | 每方最多发送 **3 条**消息、单条 **≤30 字**、仅文本禁发图片；成为好友后无条数限制、≤1000 字、可发图片 |
| **动态与评论** | 正文 ≤2000 字、最多 9 图、四档可见性 + 可选过期时间；一级/二级评论逻辑删除（`WHERE deleted = 0` 条件更新确保 `comment_count` 准确） |
| **图片上传** | 支持 `jpg / jpeg / png / webp / gif`，单张 ≤10MB，限定 6 大业务场景（`avatar`、`profile-cover`、`post`、`team-cover`、`chat`、`misc`） |
| **14 类站内通知** | `FRIEND_REQUEST` · `FRIEND_ACCEPTED` · `FRIEND_REJECTED` · `TEAM_APPLY` · `TEAM_APPROVED` · `TEAM_REJECTED` · `TEAM_REMOVED` · `TEAM_DISSOLVED` · `POST_LIKE` · `POST_COMMENT` · `POST_REPLY` · `POST_FAVORITE` · `TEAM_LIKE` · `TEAM_FAVORITE` |

---

## 🔌 API 文档预览

后端集成 `springdoc-openapi 2.6.0`，启动后访问 `http://localhost:8080/swagger-ui.html` 即可在线调试全部 **18 个控制器**接口（支持 JWT `Authorize` 鉴权）。

<div align="center">
  <img src="docs/assets/readme/swagger-showcase.png" alt="UniLink Swagger OpenAPI 3.0 接口文档" width="100%" />
</div>

<details>
<summary><strong>📋 展开查看接口模块一览</strong></summary>
<br />

| 模块 | 路径前缀 | 代表接口 |
| :--- | :--- | :--- |
| 认证会话 | `/api/auth/**` | 注册、登录、登出、当前用户 |
| 用户与标签 | `/api/users/**`、`/api/tags/**` | 资料/引导/标签/密码/邮箱/头像与背景上传、自定义标签 |
| 广场与搜索 | `/api/plaza/**`、`/api/search/**` | 资料卡筛选、动态流、在线批量查询、三 Tab 搜索 |
| 动态与评论 | `/api/posts/**`、`/api/me/**` | 发布/详情/删除、点赞/收藏、一二级评论、我的列表 |
| 好友与黑名单 | `/api/friends/**`、`/api/blocks/**` | 申请/同意/拒绝/撤回、好友列表/删除、拉黑管理 |
| 队伍与群聊 | `/api/teams/**` | 创建/编辑/详情、三种入队方式、审批、公告、成员管理、解散 |
| 实时聊天 | `/api/chat/**`、`/ws` | 会话列表、打开私聊、历史分页、幂等发消息、已读回执 |
| 通知与推荐 | `/api/notifications/**`、`/api/recommendations` | 通知列表、未读数、已读标记、同频推荐 |
| 治理与后台 | `/api/reports`、`/api/admin/**` | 举报提交、后台概览、举报处理、封禁/解封、下架/解散/删标签 |
| 文件上传 | `/api/files/upload` | 统一多场景图片上传 |

</details>

---

## 🛠️ 技术栈

| 分层 | 核心技术 |
| :--- | :--- |
| **移动端 App** | Flutter · Dart · Riverpod 2.6 · Dio 5.7 · `web_socket_channel` · `flutter_secure_storage` · `image_picker` · `flutter_svg` |
| **Web 管理后台** | Flutter Web · Dio · 自定义 `AdminStore` 与常驻侧栏壳层 |
| **后端核心** | Java 17 · Spring Boot 3.3.5 · Spring Security · MyBatis-Plus 3.5.7 · Flyway · springdoc-openapi 2.6.0 |
| **数据与中间件** | MySQL 8.0（`utf8mb4`）· Redis 7 · Redisson 3.37.0（分布式锁与 Watchdog 续期） |
| **实时与安全** | 原生 WebSocket（JSON 帧协议）· JJWT 0.12.6（HS256/HS384）· BCrypt · 魔数校验 · 敏感词过滤 |
| **视觉与排版** | 「日光会客厅」设计系统 · 亮/暗双主题 · `NotoSerifSC` + `NotoSansSC` 字体体系 |

---

## 📂 仓库结构

```text
UniLink - Social App/
├── backend/                  # Spring Boot 3.3.5 模块化单体后端（12 模块 · 23 表）
│   ├── src/main/java/com/unilink/
│   │   ├── auth/ user/ friend/ post/ team/ chat/
│   │   ├── notification/ recommend/ moderation/ admin/
│   │   ├── file/ ws/ common/ config/ security/
│   └── src/main/resources/
│       ├── db/migration/     # Flyway 版本化 SQL 迁移（V1–V3）
│       └── com/unilink/**/mapper/*.xml
├── unilink-app-code/         # Flutter App（36 屏 UI + 全业务接口与 WS 接入）
│   └── lib/{core,features,screens,widgets}/
├── unilink-admin-code/       # Flutter Web 管理后台（7 屏）
├── design/                   # 原始 HTML/CSS/JS 设计稿与交接资源
├── docs/
│   ├── assets/readme/        # README 视觉资产与实拍截图
│   ├── diagrams/             # 4 张可编辑 .drawio 架构/ER/流程图
│   ├── design/               # 信息架构（IA）
│   └── superpowers/          # 产品 Spec 与 Phase 1–6 实施计划
├── docker-compose.yml        # 可选标准化环境（MySQL 8 + Redis 7）
├── AGENTS.md                 # 仓库级开发规范与协作约束（必读）
└── VERIFICATION.md           # UI 视觉优化与回归验证记录
```

---

## 🚀 快速开始

### 1. 环境要求

- **JDK** 17+（Maven Wrapper 已内置）
- **Flutter** SDK（支持 Web / Android / iOS）
- **MySQL** 8.0 & **Redis** 7（或使用仓库内 `docker-compose.yml` 一键启动）

### 2. 启动基础设施

```bash
# 方式一：使用 Docker Compose 启动 MySQL 8 与 Redis 7
docker compose up -d

# 方式二：直连本地已安装的 MySQL 8 与 Redis 服务（创建 unilink 与 unilink_test 库）
```

### 3. 环境变量配置（推荐）

后端所有敏感配置均支持环境变量覆盖，生产环境部署前请务必替换默认值（详见 `backend/src/main/resources/application.yml`）：

| 变量名 | 说明 |
| :--- | :--- |
| `DB_URL` | MySQL JDBC URL（需包含 `connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true`） |
| `DB_USERNAME` / `DB_PASSWORD` | 数据库账号与密码 |
| `JWT_SECRET` | JWT 签名密钥（至少 32 位高强度随机字符串） |
| `ADMIN_USERNAME` / `ADMIN_PASSWORD` | 首次启动自动创建的管理员账号与密码 |

### 4. 启动后端服务

```bash
cd backend
./mvnw spring-boot:run
# 服务地址：http://localhost:8080
# Swagger UI：http://localhost:8080/swagger-ui.html
```

> Windows PowerShell 请将 `./mvnw` 替换为 `.\mvnw.cmd`。首次启动时 Flyway 会自动建表并写入预设标签种子数据。

### 5. 启动 Flutter App 与管理后台

```bash
# 1) Flutter App（默认连接 http://localhost:8080；Android 模拟器传 http://10.0.2.2:8080）
cd unilink-app-code
flutter pub get
flutter run -d chrome --web-port=8081 --dart-define=API_BASE_URL=http://localhost:8080

# 2) Flutter Web 管理后台
cd unilink-admin-code
flutter pub get
flutter run -d chrome --web-port=8082 --dart-define=API_BASE_URL=http://localhost:8080
```

> 真机调试时传入局域网地址：`--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8080`。

---

## ✅ 测试与实施进度

### 质量门禁

```bash
# 后端单元与集成测试（97 / 97 通过）
cd backend && ./mvnw test

# Flutter App 静态分析与测试（39 / 39 通过）
cd unilink-app-code && flutter analyze && flutter test

# Flutter Web 管理后台静态分析与测试（6 / 6 通过）
cd unilink-admin-code && flutter analyze && flutter test
```

> `unilink-app-code/test/live_e2e_smoke_test.dart` 与 `unilink-admin-code/test/live_admin_e2e_smoke_test.dart` 为直连真实后端的 3 段端到端冒烟测试，传入 `--dart-define=RUN_LIVE_E2E=true` 可按需执行。

### 路线图

| 阶段 | 核心内容 | 状态 |
| :--- | :--- | :---: |
| **Phase 1** | 后端基础设施、Flyway 23 表、认证/会话/新手引导网关、资料/标签/文件上传 | ✅ 已完成 |
| **Phase 2** | 广场筛选、动态流、四档可见性、点赞/收藏、一二级评论、计数缓存 | ✅ 已完成 |
| **Phase 3** | 好友申请/关系/拉黑、队伍全生命周期、Redisson 分布式锁 | ✅ 已完成 |
| **Phase 4** | 原生 WebSocket `/ws`、陌生人破冰额度、幂等消息、14 类通知 | ✅ 已完成 |
| **Phase 5** | 同频推荐与搜索、敏感词/限流、举报与封禁联动、管理后台 12 个 API | ✅ 已完成 |
| **Phase 6** | Flutter App 36 屏与管理后台 7 屏全量联调、真机适配、图片裁剪与 E2E 验收 | ✅ 已完成 |
| **Next** | 英文版文档（`README_EN.md`）、对象存储（OSS）驱动、容器化 CI/CD | 🗺️ 规划中 |

---

## 📚 文档索引

| 文档 | 说明 |
| :--- | :--- |
| [AGENTS.md](AGENTS.md) | 仓库级开发规范、提交格式与协作硬约束（必读） |
| [产品与技术设计文档（Spec）](docs/superpowers/specs/2026-12-18-unilink-design.md) | 业务规则、技术架构、安全设计与接口约定 |
| [信息架构（IA）](docs/design/information-architecture.md) | 页面结构、状态流转与导航关系 |
| [总实施计划（Phase 1–6）](docs/superpowers/plans/2026-12-18-unilink-master-plan.md) | 错误码分段与分阶段落地规范 |
| [backend/README.md](backend/README.md) | 后端模块说明与接口清单 |
| [VERIFICATION.md](VERIFICATION.md) | UI 视觉优化与回归验证记录 |
| `docs/diagrams/*.drawio` | 系统架构图、功能结构图、ER 图、核心业务流程图 |

---

## 🤝 协作与协议

- **提交规范**：遵循中文 Conventional Commits，格式为 `<type>(<scope>): <中文描述>`（如 `feat(backend-lock): 引入Redisson分布式锁并加固入队并发安全`）。
- **开源协议**：仓库当前处于私有开发阶段，公开后将补充正式开源协议文件（拟采用 **MIT License**）。

<div align="center">
  <br />
  <img src="docs/assets/readme/logo.png" alt="UniLink" width="40" />
  <br />
  <sub><strong>UniLink · 日光会客厅</strong> — 让每一次打招呼都更安心。</sub>
</div>
