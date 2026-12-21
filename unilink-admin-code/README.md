# UniLink · 管理后台 — Flutter Web / App

根据 `design/unilink-admin`（7 屏，1440×900）实现的 Flutter 管理后台。
按交接说明，项目建在目标目录下的独立子项目 `unilink-admin-code/` 中，与
`unilink-app-code/` 的 App 项目分开。

- Flutter 3.50.3 / Dart 3.14.3
- 依赖：`flutter_svg 2.6.0`
- 设计逻辑尺寸：1440 × 900；窗口窄于 1180 时保留最小工作宽度并横向滚动

## 运行

```powershell
cd "C:\Users\zhangzhl7\Desktop\UniLink - Social App\unilink-admin-code"
flutter pub get
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 7357 --no-web-resources-cdn
```

- 概览：`http://localhost:7357/#/`
- 登录：`http://localhost:7357/#/login`
- 举报：`http://localhost:7357/#/reports`
- 用户：`http://localhost:7357/#/users`
- 动态：`http://localhost:7357/#/posts`
- 队伍：`http://localhost:7357/#/teams`
- 标签：`http://localhost:7357/#/tags`

## 页面

| 页面 | 路由 | 设计文件 |
| --- | --- | --- |
| 概览 | `/` | index.html |
| 管理员登录 | `/login` | login.html |
| 举报管理 | `/reports` | reports.html |
| 用户管理 | `/users` | users.html |
| 动态管理 | `/posts` | posts.html |
| 队伍管理 | `/teams` | teams.html |
| 标签管理 | `/tags` | tags.html |

## 实现

- `lib/widgets/admin_ui.dart`：管理后台共用侧栏、顶栏、页面头、按钮、标签、状态、
  头像、搜索框、筛选标签、面板、表格、弹窗、Toast 等桌面组件。
- `lib/screens/`：每屏一个 Dart 文件。
- `lib/theme.dart`：由设计稿 `tokens.css` 映射的亮 / 暗配色、字体与圆角。
- `assets/icons/`：从设计稿导出的 48 个 Tabler SVG 图标。
- `assets/fonts/`：与 App 同源的 Noto Sans SC / Noto Serif SC 静态字重。

### 已接上的交互

- 登录表单：非空校验、密码显示切换、进入概览。
- 举报：待处理 / 已处理 / 已驳回筛选、处理弹窗（驳回、删除、封禁、解散）、处理后计数与列表同步。
- 用户：昵称 / 用户名 / 手机号搜索、封禁确认、解封。
- 动态：作者 / 内容搜索、下架确认、状态同步、已下架记录只读。
- 队伍：队伍名 / 队长搜索、解散确认与列表计数同步。
- 标签：删除确认、删除后行与空态同步、计数同步。
- 侧栏路由切换、退出到登录页；按钮 Toast 反馈。

### 第二轮视觉收尾：列表页表格列宽对齐

原实现用估算的固定列宽，导致各列表的「内容摘要 / 可见性 / 状态 / 操作」等列
与浏览器自动表格布局不一致。本轮用本机无头 Chrome 读取设计稿 DOM 的真实列宽，
把 5 个列表页改为按设计宽度比例的弹性列（1440×900 下合计正好 1134px）：

| 页面 | 列宽权重（左到右） |
| --- | --- |
| posts | 112 / 125 / 357 / 107 / 121 / 136 / 176 |
| users | 139 / 302 / 168 / 150 / 157 / 218 |
| reports | 132 / 269 / 201 / 103 / 160 / 143 / 126 |
| teams | 134 / 352 / 86 / 108 / 98 / 145 / 211 |
| tags | 368 / 207 / 172 / 210 / 177 |

同时把表头单元格的行高从 1.4 调整为设计稿的 1.55，使表头高度从约 39px
变为与设计稿一致的 40px。五页复测差异明显下降：

| 页面 | 首轮 | 本轮 |
| --- | ---: | ---: |
| posts | 11.6% | **6.9%** |
| users | 8.7% | **5.7%** |
| teams | 10.3% | **6.1%** |
| reports | 6.9% | **5.1%** |
| tags | 5.9% | **4.3%** |

概览页的「今天的节奏」面板补上了 `.day-pulse` 外层的 `17px 18px 16px` 内边距
（里面 `panel-head` 与行容器本身还有 18px 内缩），标题、行线与边界回到设计稿位置；
概览差异从 9.7% 降到 **8.9%**。右侧值班便签的旋转与换行仍是概览页剩余差异的主要来源。

## 验收

- `flutter analyze`：无 error。
- `flutter test`：通过。
- `flutter build web --no-web-resources-cdn`：通过。
- 7 / 7 屏已用 `compare_design` 与设计稿对照（1440×900）：
  - login 6.1%、index 8.9%、reports 5.1%、users 5.7%、
    posts 6.9%、teams 6.1%、tags 4.3%
  - 合计范围 **4.3%–8.9%**；未达到 3% 逐像素阈值，剩余差异主要来自
    CanvasKit 字体抗锯齿与概览 / 登录页的版式细节。
- 概览设计稿页面高 937px，实现为 900px 一屏；其余屏均为一屏高。
- 完成后用无头 Chrome 对生产构建 `build/web` 做路由回归：7 / 7 加载成功、
  运行时异常 0（1440×900，覆盖 `/`、`/login`、`/reports`、`/users`、`/posts`、`/teams`、`/tags`）。
