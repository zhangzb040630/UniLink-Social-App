<div align="center">

<img src="docs/assets/readme/banner.png" alt="UniLink · Daylight Living Room" width="100%" />

<br />

<img src="docs/assets/readme/logo.png" alt="UniLink Logo" width="72" />

<h3>UniLink · Daylight Living Room</h3>
<p><strong>A full-stack social platform for meeting like-minded strangers across all age groups</strong></p>
<p>Built around a warm public plaza &amp; living-room model — discover people via profile cards, social feeds,<br />explainable matching, and group activities without needing contact info upfront.</p>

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
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a>
</p>

<p>
  <a href="#-feature-highlights">Highlights</a> ·
  <a href="#-product-showcase">Showcase</a> ·
  <a href="#-ui-preview">UI Preview</a> ·
  <a href="#-core-features">Features</a> ·
  <a href="#-web-admin-console">Admin</a> ·
  <a href="#-system-architecture">Architecture</a> ·
  <a href="#-engineering-highlights">Engineering</a> ·
  <a href="#-quick-start">Quick Start</a> ·
  <a href="#-documentation">Docs</a>
</p>

<br />

<a href="https://zhangzb040630.github.io/UniLink-Social-App/">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/unilink-ui-product-animation-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/unilink-ui-product-animation.svg" />
    <img src="docs/assets/unilink-ui-product-animation.svg" alt="UniLink · Daylight Living Room 60fps SVG Product Animation" width="100%" />
  </picture>
</a>
<br />
<sub>
  <strong>60fps Vector Animation (SVG · Auto Light/Dark Theme · <code>prefers-reduced-motion</code> Ready)</strong><br />
  <a href="https://zhangzb040630.github.io/UniLink-Social-App/">Live Interactive Demo (GitHub Pages)</a> ·
  <a href="docs/assets/unilink-ui-product-animation.html">Local HTML</a> ·
  <a href="docs/assets/unilink-ui-product-animation.svg">Light SVG</a> ·
  <a href="docs/assets/unilink-ui-product-animation-dark.svg">Dark SVG</a>
</sub>

</div>

---

## 📌 Overview

**UniLink · Daylight Living Room** is a complete full-stack social platform taken from product spec, information architecture, and visual design through to production-grade frontend and backend implementation. The repository houses **3 independent projects**: a Flutter mobile app, a Flutter Web admin console, and a Spring Boot 3 modular monolith backend.

| Dimension | Scale & Metrics |
| :--- | :--- |
| 📱 **Mobile App** (`unilink-app-code`) | **36 screens** · Light / Dark "Daylight Living Room" themes · Riverpod + Dio + Native WebSocket |
| 🖥️ **Web Admin Console** (`unilink-admin-code`) | **7 screens** · Persistent sidebar shell · Isolated `ROLE_ADMIN` authentication |
| ⚙️ **Modular Monolith Backend** (`backend`) | **12 domain modules** · **18 controllers** · RESTful API + Native WebSocket `/ws` |
| 🗄️ **Relational Schema** (`Flyway`) | **23 MySQL 8 tables** (`utf8mb4` · versioned migrations · end-to-end UTC) |
| ⚡ **Caching, State & Concurrency** | Redis 7 + **Redisson 3.37** Watchdog distributed locks · multi-level caching & rate limiting |
| 🧪 **Automated Test Coverage** | Backend **97** + App **39** + Admin **6** = **142 passed** + 3 Live E2E smoke tests |

> **All screenshots are captured directly from the live Flutter App and Web Admin Console connected to local Spring Boot + MySQL + Redis services.**

---

## 🖼️ Product Showcase

> Automatically adapts to your GitHub **light / dark** appearance mode — switch themes to toggle between the *Daylight Living Room* and *Night Living Room*.

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/unilink-ui-product-showcase-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/unilink-ui-product-showcase.png" />
    <img src="docs/assets/unilink-ui-product-showcase.png" alt="UniLink UI Product Showcase" width="100%" />
  </picture>
  <br />
  <sub><strong>UI Product Showcase (1920×1080 Light/Dark Editions)</strong> · Composited from live Flutter App &amp; Web Admin renders</sub>
</div>

---

## 🌟 Feature Highlights

<table>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/app_plaza_profiles.png" width="46%" alt="Light Plaza" />
        &nbsp;
        <img src="docs/assets/readme/framed/dark_plaza_profiles.png" width="46%" alt="Dark Plaza" />
      </div>
      <h4>☀️ / 🌙 Dual Light &amp; Dark Themes</h4>
      Warm paper-linen daylight surfaces with washi-tape cards paired with a soothing midnight-navy night theme across all 36 screens — toggleable inside the app and synced with system appearance.
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/app_recommend.png" width="46%" alt="Light Recommend" />
        &nbsp;
        <img src="docs/assets/readme/framed/dark_recommend.png" width="46%" alt="Dark Recommend" />
      </div>
      <h4>🧭 Explainable Matching Engine</h4>
      No black-box recommendations: combines Jaccard tag similarity with school, city, occupation, and age-proximity bonuses to display explicit "why we recommend them" reasons while excluding friends and blocked users.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/app_chat.png" width="46%" alt="Direct Chat" />
        &nbsp;
        <img src="docs/assets/readme/framed/app_group_chat.png" width="46%" alt="Group Chat" />
      </div>
      <h4>💬 Ice-Breaker Quotas &amp; Real-Time Chat</h4>
      Stranger DMs are capped at <strong>3 messages per side, ≤30 chars each, text-only</strong> for anti-harassment safety. Becoming friends or joining a team unlocks unlimited messaging and images with idempotent HTTP fallback on WS disconnect.
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/app_team_detail.png" width="46%" alt="Team Detail" />
        &nbsp;
        <img src="docs/assets/readme/framed/app_teams.png" width="46%" alt="Teams List" />
      </div>
      <h4>🏕️ Full Team Lifecycle &amp; Concurrency Safety</h4>
      Supports open join, Q&amp;A approval, and password-protected teams. Joining automatically syncs group chat membership, backed by Redisson Watchdog distributed locks outside DB transactions to prevent overbooking.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/app_post_detail.png" width="46%" alt="Post Detail" />
        &nbsp;
        <img src="docs/assets/readme/framed/app_profile.png" width="46%" alt="User Profile" />
      </div>
      <h4>📸 4-Tier Post Visibility &amp; Pure <code>dart:ui</code> Cropper</h4>
      Publish up to 9 images with public / friends-only / selected-friends / private visibility, optional expiry, and nested comments. Includes a built-in pure <code>dart:ui</code> image cropper (1:1 avatar, 16:9 cover, multi-ratio posts) and 4-layer server upload validation.
    </td>
    <td width="50%" valign="top">
      <div align="center">
        <img src="docs/assets/readme/framed/admin_reports.png" width="94%" alt="Admin Reports" />
      </div>
      <br />
      <h4>🛡️ Isolated Governance Console &amp; Instant Ban Sync</h4>
      A standalone Flutter Web console (<code>ROLE_ADMIN</code>) for closed-loop report triage, instant session revocation on user ban, post takedowns, team dissolution, and custom tag cleanup.
    </td>
  </tr>
</table>

---

## 📱 UI Preview

> 💡 Automatically adapts to GitHub **light / dark** themes — switch themes to preview both daytime and nighttime styles.

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/hero-dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/readme/hero-light.png" />
    <img src="docs/assets/readme/hero-light.png" alt="UniLink App Core Screens Preview" width="100%" />
  </picture>
  <br />
  <sub>Left to right: Smart Match · Feed Plaza · Profile Plaza · Teams · Messages</sub>
</div>

<br />

### Selected Core Screens

<table>
  <tr>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_login.png" width="100%" alt="Login" /><br />
      <sub><strong>Login</strong><br />Account / nickname decoupling</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_post_detail.png" width="100%" alt="Post Detail" /><br />
      <sub><strong>Post Detail</strong><br />Multi-image &amp; nested replies</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_chat.png" width="100%" alt="Direct Chat" /><br />
      <sub><strong>Direct Chat</strong><br />WS push &amp; idempotent retry</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_group_chat.png" width="100%" alt="Group Chat" /><br />
      <sub><strong>Group Chat</strong><br />Announcements &amp; live sync</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_profile.png" width="100%" alt="Profile" /><br />
      <sub><strong>Profile</strong><br />Custom cover &amp; status</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_notifications.png" width="100%" alt="Notifications" /><br />
      <sub><strong>Notifications</strong><br />14 event types in real time</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/app_team_detail.png" width="100%" alt="Team Detail" /><br />
      <sub><strong>Team Detail</strong><br />Approvals &amp; member ops</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/assets/readme/framed/dark_me.png" width="100%" alt="Me (Dark)" /><br />
      <sub><strong>Me (Dark Mode)</strong><br />One-tap lighting toggle</sub>
    </td>
  </tr>
</table>

<details>
<summary><strong>📂 Expand more App screenshots (Plaza / Feed / Recommend / Teams / Messages / Me)</strong></summary>
<br />
<table>
  <tr>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_plaza_profiles.png" width="100%" /><br /><sub>Profile Plaza (Light)</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/dark_plaza_profiles.png" width="100%" /><br /><sub>Profile Plaza (Dark)</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_recommend.png" width="100%" /><br /><sub>Smart Match (Light)</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/dark_recommend.png" width="100%" /><br /><sub>Smart Match (Dark)</sub></td>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_plaza_feed.png" width="100%" /><br /><sub>Feed Plaza</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_teams.png" width="100%" /><br /><sub>Teams</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_messages.png" width="100%" /><br /><sub>Conversations</sub></td>
    <td align="center" width="25%"><img src="docs/assets/readme/framed/app_me.png" width="100%" /><br /><sub>My Living Room</sub></td>
  </tr>
</table>
</details>

---

## ✨ Core Features

<table>
  <tr>
    <td width="50%" valign="top">
      <h4>Plaza &amp; Discovery</h4>
      Dual views for Profile Cards and Social Feed. Filter by tags, gender, age range, city, and school/occupation with real-time friend status and online presence indicators.
    </td>
    <td width="50%" valign="top">
      <h4>Posts &amp; Interactions</h4>
      Publish rich text + up to 9 cropped images, 4 visibility tiers (public / friends / selected / private), optional expiration, likes, favorites, and two-level comments.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>Matching &amp; Search</h4>
      Tag Jaccard similarity plus school, city, occupation, and age-proximity weighting with human-readable match reasons, plus debounced User / Team / Tag search.
    </td>
    <td width="50%" valign="top">
      <h4>Teams &amp; Group Chat</h4>
      Public/private teams with open, Q&amp;A approval, or password entry. Automatic group chat sync, leader announcements, member removal, dissolution (read-only archive), and 3-day post-expiry auto-hide.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>Real-Time Chat &amp; Safety</h4>
      Native WebSocket <code>/ws</code> messaging with automatic HTTP fallback. Stranger ice-breaker quota (3 messages/side, ≤30 chars, text-only) unlocks unlimited chat and images once friends.
    </td>
    <td width="50%" valign="top">
      <h4>14 Notification Types</h4>
      Covers friend requests/decisions, team applies/approvals/removals/dissolutions, and post/team likes, comments, replies, and favorites — pushed live via WS or queued for offline badge counts.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>Account Security</h4>
      Decoupled login username and display nickname (random nickname generated on signup); 10-minute lockout after 5 failed logins; mutual blocking, profanity filter, rate limiting, and 4-type reporting.
    </td>
    <td width="50%" valign="top">
      <h4>Independent Admin Console</h4>
      Flutter Web console with isolated <code>ROLE_ADMIN</code> auth for live KPI overviews, report triage (dismiss / remove / ban / dissolve), and user, post, team, and custom tag governance.
    </td>
  </tr>
</table>

---

## 🖥️ Web Admin Console

An independent Flutter Web moderation & operations console (`unilink-admin-code`) with a persistent sidebar shell, flicker-free route transitions, and strict `ROLE_ADMIN` isolation.

<div align="center">
  <img src="docs/assets/readme/admin-showcase.png" alt="UniLink Web Admin Overview" width="100%" />
</div>

<details>
<summary><strong>📂 Expand remaining 6 Admin screens (Login / Reports / Users / Posts / Teams / Tags)</strong></summary>
<br />
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_login.png" width="100%" /><br /><sub>Admin Login (ROLE_ADMIN isolation)</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_reports.png" width="100%" /><br /><sub>Reports (live pending badge)</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_users.png" width="100%" /><br /><sub>Users (instant ban session kick)</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_posts.png" width="100%" /><br /><sub>Posts (immediate app takedown)</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_teams.png" width="100%" /><br /><sub>Teams (dissolve &amp; notify all)</sub></td>
    <td align="center" width="50%"><img src="docs/assets/readme/framed/admin_tags.png" width="100%" /><br /><sub>Tags (cascade unbind cleanup)</sub></td>
  </tr>
</table>
</details>

---

## 🏗️ System Architecture

The backend is a **strict-boundary modular monolith**: 12 domain packages each follow `controller / service / dto / entity / mapper`, and **cross-module calls are restricted to target `service` interfaces only** — balancing rapid development with future microservice extractability.

<div align="center">
  <img src="docs/assets/diagrams/system-architecture.svg" alt="UniLink Layered System Architecture" width="100%" />
</div>

> 📐 Editable source diagrams (`.drawio`) live in `docs/diagrams/*.drawio`.

### Key Flow Sequences

#### 1. Concurrent Team Join & Distributed Lock

The Redisson lock is acquired **outside** the database transaction, while writes execute inside `TransactionTemplate` so the lock is released **only after `COMMIT`**. Lock errors fail-closed to prevent overbooking.

<div align="center">
  <img src="docs/assets/diagrams/team-concurrency-seq.svg" alt="Concurrent Team Join & Distributed Lock Sequence" width="100%" />
</div>

#### 2. Real-Time Messaging & Idempotent HTTP Fallback

<div align="center">
  <img src="docs/assets/diagrams/realtime-chat-fallback-seq.svg" alt="Real-Time Messaging & Idempotent Fallback Sequence" width="100%" />
</div>

### Core Data Model (23 Tables by Domain)

<div align="center">
  <img src="docs/assets/diagrams/er-domain-overview.svg" alt="Core Data Model Overview (23 Tables)" width="100%" />
</div>

---

## ⚙️ Engineering Highlights

- **🔒 Redisson Watchdog Concurrency**: Redisson `3.37.0` protects `lock:team:{id}` and `lock:team-apply:{teamId}:{userId}` outside DB transactions; lock failures fail-closed.
- **⏱️ End-to-End UTC Time**: Java uses `LocalDateTime.now(ZoneOffset.UTC)`, JDBC enforces `connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true`, and SQL uses `UTC_TIMESTAMP()` exclusively (zero `NOW()`).
- **🛡️ Anti-Enumeration & Exact Allowlist**: Unauthorized or invisible resources return **404** (never leaking existence); `OnboardingGateFilter` uses an **exact path allowlist** for users who have not finished onboarding.
- **🖼️ 4-Layer Upload Validation & Client Cropper**: Server checks scenario allowlist × size (≤10MB) × extension × `Content-Type` × magic bytes with UUID storage names; client provides a pure `dart:ui` cropper.
- **⚡ Tiered Redis Key Strategy**: `session:{sid}`, `ws:online:{userId}`, versioned feed cache (`feed:posts:ver`), `post:stats:{id}`, `tags:all`, `admin:overview`, `rec:{userId}` (TTL 5m), `login:fail:{username}`, rate-limit buckets, and Redisson locks.
- **📐 Unified Response & Error Codes**: `{ "code": 0, "message": "ok", "data": ... }` with modular error segments (`400xx–429xx` gateway, `100xx` auth/user, `200xx` friend, `300xx` post, `410xx` team, `500xx` chat, `600xx` moderation/admin).

---

## 🔌 API Documentation

Powered by `springdoc-openapi 2.6.0`. Once running, open `http://localhost:8080/swagger-ui.html` to test all **18 controllers** with JWT `Authorize`.

<div align="center">
  <img src="docs/assets/readme/swagger-showcase.png" alt="UniLink Swagger OpenAPI 3.0 Docs" width="100%" />
</div>

---

## 🛠️ Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Mobile App** | Flutter · Dart · Riverpod 2.6 · Dio 5.7 · `web_socket_channel` · `flutter_secure_storage` · `image_picker` · `flutter_svg` |
| **Web Admin** | Flutter Web · Dio · Custom `AdminStore` & persistent sidebar shell |
| **Backend** | Java 17 · Spring Boot 3.3.5 · Spring Security · MyBatis-Plus 3.5.7 · Flyway · springdoc-openapi 2.6.0 |
| **Data & Cache** | MySQL 8.0 (`utf8mb4`) · Redis 7 · Redisson 3.37.0 (Watchdog distributed locks) |
| **Realtime & Auth** | Native WebSocket (JSON frame protocol) · JJWT 0.12.6 · BCrypt · Magic-byte validation |
| **Design System** | *Daylight Living Room* · Light/Dark themes · `NotoSerifSC` + `NotoSansSC` typography |

---

## 🚀 Quick Start

### 1. Prerequisites
- **JDK** 17+ (Maven Wrapper included)
- **Flutter** SDK (Web / Android / iOS)
- **MySQL** 8.0 & **Redis** 7 (or `docker compose up -d`)

### 2. Start Backend

```bash
cd backend
./mvnw spring-boot:run
# API:     http://localhost:8080
# Swagger: http://localhost:8080/swagger-ui.html
```

> On Windows PowerShell, use `.\mvnw.cmd`. Flyway automatically creates tables and seeds preset tags on first launch.

### 3. Start Flutter App & Admin Console

```bash
# Flutter App (use http://10.0.2.2:8080 for Android emulator)
cd unilink-app-code
flutter pub get
flutter run -d chrome --web-port=8081 --dart-define=API_BASE_URL=http://localhost:8080

# Flutter Web Admin Console
cd unilink-admin-code
flutter pub get
flutter run -d chrome --web-port=8082 --dart-define=API_BASE_URL=http://localhost:8080
```

### 4. Tests

```bash
cd backend && ./mvnw test                              # 97 / 97 passed
cd unilink-app-code && flutter analyze && flutter test # 39 / 39 passed
cd unilink-admin-code && flutter analyze && flutter test # 6 / 6 passed
```

---

## 📚 Documentation

| Document | Description |
| :--- | :--- |
| [README.zh-CN.md](README.zh-CN.md) | Full Chinese documentation (中文完整版) |
| [AGENTS.md](AGENTS.md) | Repository engineering guidelines & commit conventions |
| [Product & Tech Spec](docs/superpowers/specs/2026-12-18-unilink-design.md) | Business rules, security design, and API contract |
| [Information Architecture](docs/design/information-architecture.md) | Screen inventory, states, and navigation flows |
| [Master Plan (Phase 1–6)](docs/superpowers/plans/2026-12-18-unilink-master-plan.md) | Error code ranges and implementation roadmap |
| [backend/README.md](backend/README.md) | Backend module guide & endpoint list |
| [VERIFICATION.md](VERIFICATION.md) | UI polish & regression verification log |
| `docs/diagrams/*.drawio` | Editable architecture, feature, ER & flow diagrams |

---

## 🤝 Contributing & License

- **Commit Convention**: Chinese Conventional Commits — `<type>(<scope>): <description>`.
- **License**: Currently private; planned release under **MIT License**.

<div align="center">
  <br />
  <img src="docs/assets/readme/logo.png" alt="UniLink" width="40" />
  <br />
  <sub><strong>UniLink · Daylight Living Room</strong> — Making every hello feel safe and natural.</sub>
</div>
