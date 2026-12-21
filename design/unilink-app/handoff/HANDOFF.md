# 交接：unilink-app → Flutter（Dart，跨端 App / Web）

> 给写代码的模型看：照这份把设计稿做成真页面。设计稿就是源码——每屏一个 HTML，样式在 tokens.css 等样式表里；元素上的行内 `style="…"` 多半是用户在工作台里手调的，值以它为准（做成组件时并进组件的样式）。先读源文件（现在的，别照你之前写过的内容），截图只用来对照，别凭截图猜数值。

## 做什么

- 设计目录：`C:\Users\zhangzhl7\Desktop\UniLink - Social App\design\unilink-app`（36 屏，app 390×844）
- 响应式设备（CSS px）：390x844。同一屏适配所选设备，逐个检查滚动、换行和导航。
- 做到：`C:\Users\zhangzhl7\Desktop\UniLink - Social App\unilink-app-code`（新建 Flutter 工程）
- 框架：Flutter（Dart，跨端 App / Web）
- 生成时间：2026-12-18 16:34（UTC+8）

## 做成 Flutter

- 先运行 `flutter --version`。本机没有 Flutter SDK 时，停下并告知用户。
- 设计稿 CSS px 按 1:1 映射为 Flutter 逻辑像素；文本行高配合 `TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even)` 对齐 CSS 垂直居中。页面放在 `lib/screens/`，照下表在 `MaterialApp.routes` 登记，共用组件放在 `lib/widgets/`。
- `icons.svg` 里的每个 `<symbol>` 单独导出为 SVG，保留 `viewBox`。先运行 `flutter pub add flutter_svg`，用 `SvgPicture.asset` 显示并在 `pubspec.yaml` 的 `flutter.assets` 登记。自定义字体及中文字体用 TTF / OTF 在 `flutter.fonts` 登记并设为 `ThemeData.fontFamily`，避免离线 CanvasKit 回退字体缺失或显示方块。

## 屏幕和路由

| 屏 | 设计文件 | 建议路由 | 截图（handoff/shots/） | 跳到 |
| --- | --- | --- | --- | --- |
| 回来啦 · UniLink | login.html | `/login` | login-1.jpg、login-2.jpg | register |
| 先认识一下 · UniLink | onboarding.html | `/onboarding` | onboarding-1.jpg、onboarding-2.jpg | — |
| 广场 · UniLink | plaza.html | `/plaza` | plaza-1.jpg、plaza-2.jpg、plaza-3.jpg | search、profile、post-detail、recommend、teams、messages、me、publish、create-team |
| 推荐 · UniLink | recommend.html | `/recommend` | recommend-1.jpg、recommend-2.jpg | chat、plaza、teams、messages、me |
| 队伍 · UniLink | teams.html | `/teams` | teams-1.jpg、teams-2.jpg、teams-3.jpg | search、team-detail、plaza、recommend、messages、me |
| 消息 · UniLink | messages.html | `/messages` | messages-1.jpg | chat、group-chat、post-detail、team-detail、plaza、recommend、teams、me |
| 我的会客厅 · UniLink | me.html | `/me` | me-1.jpg、me-2.jpg | edit-profile、plaza、my-posts、my-likes、my-favorites、my-teams、friends、blacklist、settings、recommend、teams、messages |
| 陈野的主页 · UniLink | profile.html | `/profile` | profile-1.jpg、profile-2.jpg | plaza、chat、post-detail、report |
| 今晚西湖夜跑 · 5km · UniLink | team-detail.html | `/team-detail` | team-detail-1.jpg、team-detail-2.jpg | teams、profile、group-chat |
| 陈野 · 私聊 · UniLink | chat.html | `/chat` | chat-1.jpg | messages |
| 今晚西湖夜跑 · 群聊 · UniLink | group-chat.html | `/group-chat` | group-chat-1.jpg、group-chat-2.jpg | team-detail |
| 说说此刻 · UniLink | publish.html | `/publish` | publish-1.jpg | plaza、friend-picker |
| 动态详情 · UniLink | post-detail.html | `/post-detail` | post-detail-1.jpg、post-detail-2.jpg | plaza、image-viewer |
| 设置 · UniLink | settings.html | `/settings` | settings-1.jpg | me、change-password、blacklist |
| 搜索 · UniLink | search.html | `/search` | search-1.jpg | plaza、profile、team-detail、tag-users |
| 发起一个小局 · UniLink | create-team.html | `/create-team` | create-team-1.jpg、create-team-2.jpg | teams |
| 编辑资料 · UniLink | edit-profile.html | `/edit-profile` | edit-profile-1.jpg、edit-profile-2.jpg | me |
| 我的动态 · UniLink | my-posts.html | `/my-posts` | my-posts-1.jpg | me、post-detail |
| 我的点赞 · UniLink | my-likes.html | `/my-likes` | my-likes-1.jpg | me、post-detail、plaza、teams |
| 我的收藏 · UniLink | my-favorites.html | `/my-favorites` | my-favorites-1.jpg | me、post-detail、plaza、teams |
| 好友 · UniLink | friends.html | `/friends` | friends-1.jpg | me、friend-requests、profile、chat |
| 好友申请 · UniLink | friend-requests.html | `/friend-requests` | friend-requests-1.jpg | friends |
| 黑名单 · UniLink | blacklist.html | `/blacklist` | blacklist-1.jpg | settings |
| 举报 · UniLink | report.html | `/report` | report-1.jpg | profile |
| 修改密码 · UniLink | change-password.html | `/change-password` | change-password-1.jpg | settings |
| 我的队伍 · UniLink | my-teams.html | `/my-teams` | my-teams-1.jpg | me、edit-team、team-approvals、plaza |
| 审批申请 · UniLink | team-approvals.html | `/team-approvals` | team-approvals-1.jpg | my-teams |
| 正在开门 · UniLink | splash.html | `/splash` | splash-1.jpg | — |
| 创建账号 · UniLink | register.html | `/register` | register-1.jpg、register-2.jpg | login |
| 选择好友 · UniLink | friend-picker.html | `/friend-picker` | friend-picker-1.jpg | publish |
| #摄影 · 标签用户 · UniLink | tag-users.html | `/tag-users` | tag-users-1.jpg、tag-users-2.jpg | search |
| 查看图片 · UniLink | image-viewer.html | `/image-viewer` | image-viewer-1.jpg | post-detail |
| 答题入队 · UniLink | join-answer.html | `/join-answer` | join-answer-1.jpg | teams |
| 密码入队 · UniLink | join-password.html | `/join-password` | join-password-1.jpg | teams |
| 编辑队伍 · UniLink | edit-team.html | `/edit-team` | edit-team-1.jpg、edit-team-2.jpg | my-teams |
| 先坐一会儿 · UniLink | onboarding-flow.html | `/onboarding-flow` | onboarding-flow-1.jpg | onboarding |

## 设计变量

`tokens.css` 里 51 个变量（颜色 14 个：`--avatar-cobalt: #2348d8`、`--avatar-cobalt-ink: #ffffff`、`--avatar-sun: #ffd34e`、`--avatar-sun-ink: #17223b`、`--avatar-coral: #b64f35`、`--avatar-coral-ink: #fff9ed`、`--avatar-sage: #2f7d63`、`--avatar-sage-ink: #fff9ed`、`--avatar-indigo: #5d59c9`、`--avatar-indigo-ink: #fff9ed` …）。

- 将 `tokens.css` 映射到 `lib/theme/tokens.dart`，用 `ThemeData`、`ColorScheme` 和 `TextTheme` 统一颜色和文字样式，间距、圆角和阴影用共用常量。
- 别的样式表：`app.css`、`chat.css`、`collections.css`（照实际用到的值映射到组件和主题）

## 几屏共用的部分（做成组件）

- `.app`：36 屏都有（login、onboarding、plaza、recommend、teams、messages、me、profile、team-detail、chat、group-chat、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、splash、register、friend-picker、tag-users、image-viewer、join-answer、join-password、edit-team、onboarding-flow）→ `App` 组件
- `.sb-icons`：36 屏都有（login、onboarding、plaza、recommend、teams、messages、me、profile、team-detail、chat、group-chat、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、splash、register、friend-picker、tag-users、image-viewer、join-answer、join-password、edit-team、onboarding-flow）→ `SbIcons` 组件
- `.status-bar`：36 屏都有（login、onboarding、plaza、recommend、teams、messages、me、profile、team-detail、chat、group-chat、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、splash、register、friend-picker、tag-users、image-viewer、join-answer、join-password、edit-team、onboarding-flow）→ `StatusBar` 组件
- `.screen`：32 屏都有（login、onboarding、plaza、recommend、teams、messages、me、profile、team-detail、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、register、friend-picker、tag-users、join-answer、join-password、edit-team、onboarding-flow）→ `Screen` 组件
- `.home-bar`：29 屏都有（login、onboarding、profile、team-detail、chat、group-chat、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、splash、register、friend-picker、tag-users、image-viewer、edit-team、onboarding-flow）→ `HomeBar` 组件
- `.btn`：27 屏都有（login、onboarding、plaza、recommend、profile、team-detail、chat、publish、settings、search、create-team、edit-profile、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、register、friend-picker、tag-users、join-answer、join-password、edit-team）→ `Btn` 组件
- `.icon-btn`：26 屏都有（plaza、me、profile、team-detail、chat、group-chat、publish、post-detail、settings、search、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、register、friend-picker、tag-users、edit-team）→ `IconBtn` 组件
- `.topbar-nav`：23 屏都有（profile、team-detail、publish、post-detail、settings、create-team、edit-profile、my-posts、my-likes、my-favorites、friends、friend-requests、blacklist、report、change-password、my-teams、team-approvals、register、friend-picker、tag-users、join-answer、join-password、edit-team）→ `TopbarNav` 组件
- `.field`：16 屏都有（login、onboarding、plaza、recommend、profile、chat、search、create-team、edit-profile、report、change-password、register、tag-users、join-answer、join-password、edit-team）→ `Field` 组件
- `.card`：15 屏都有（plaza、recommend、teams、me、profile、team-detail、publish、search、my-posts、my-likes、my-favorites、friend-requests、my-teams、team-approvals、tag-users）→ `Card` 组件
- `.grow`：12 屏都有（recommend、me、profile、team-detail、chat、publish、search、my-likes、my-favorites、my-teams、tag-users、image-viewer）→ `Grow` 组件
- `.sheet`：12 屏都有（plaza、recommend、teams、profile、team-detail、chat、settings、search、blacklist、tag-users、join-answer、join-password）→ `Sheet` 组件
- `.list-card`：10 屏都有（teams、messages、me、profile、team-detail、settings、search、friends、blacklist、friend-picker）→ `ListCard` 组件
- `.textlink`：9 屏都有（login、messages、me、team-detail、search、edit-profile、my-posts、my-likes、my-favorites）→ `Textlink` 组件

## 组件

- 每个组件实现为一个代码文件，多个路由引用同一个组件文件，别每屏复制。

### BottomNav

- 设计文件 `components/bottom-nav.html` → 组件文件 `lib/widgets/bottom_nav.dart`
- 参数 `active`（必填）
- 插槽 无
- `data-status` 无
- `data-variant` 无
- 用在 `plaza.html`、`recommend.html`、`teams.html`、`messages.html`、`me.html`
- 读取 mock 字段 无

### StatusBar

- 设计文件 `components/status-bar.html` → 组件文件 `lib/widgets/status_bar.dart`
- 参数 无
- 插槽 无
- `data-status` 无
- `data-variant` 无
- 用在 `login.html`、`onboarding.html`、`plaza.html`、`recommend.html`、`teams.html`、`messages.html`、`me.html`、`profile.html`、`team-detail.html`、`chat.html`、`group-chat.html`、`publish.html`、`post-detail.html`、`settings.html`、`search.html`、`create-team.html`、`edit-profile.html`、`my-posts.html`、`my-likes.html`、`my-favorites.html`、`friends.html`、`friend-requests.html`、`blacklist.html`、`report.html`、`change-password.html`、`my-teams.html`、`team-approvals.html`、`splash.html`、`register.html`、`friend-picker.html`、`tag-users.html`、`image-viewer.html`、`join-answer.html`、`join-password.html`、`edit-team.html`、`onboarding-flow.html`
- 读取 mock 字段 无

### ThemeToggle

- 设计文件 `components/theme-toggle.html` → 组件文件 `lib/widgets/theme_toggle.dart`
- 参数 无
- 插槽 无
- `data-status` 无
- `data-variant` 无
- 用在 `me.html`
- 读取 mock 字段 无

## 交互和状态

- login.html：2 个输入控件（做成受控组件、加校验和出错状态）
- onboarding.html：1 个输入控件（做成受控组件、加校验和出错状态）
- plaza.html：3 个输入控件（做成受控组件、加校验和出错状态）
- recommend.html：1 段脚本（改成框架里的状态和事件）；1 个输入控件（做成受控组件、加校验和出错状态）
- profile.html：1 个输入控件（做成受控组件、加校验和出错状态）
- chat.html：2 个输入控件（做成受控组件、加校验和出错状态）
- group-chat.html：1 个输入控件（做成受控组件、加校验和出错状态）
- publish.html：3 个输入控件（做成受控组件、加校验和出错状态）
- post-detail.html：1 个输入控件（做成受控组件、加校验和出错状态）
- search.html：2 个输入控件（做成受控组件、加校验和出错状态）
- create-team.html：6 个输入控件（做成受控组件、加校验和出错状态）
- edit-profile.html：7 个输入控件（做成受控组件、加校验和出错状态）
- friends.html：1 个输入控件（做成受控组件、加校验和出错状态）
- report.html：6 个输入控件（做成受控组件、加校验和出错状态）
- change-password.html：3 个输入控件（做成受控组件、加校验和出错状态）
- register.html：5 个输入控件（做成受控组件、加校验和出错状态）
- friend-picker.html：6 个输入控件（做成受控组件、加校验和出错状态）
- tag-users.html：1 个输入控件（做成受控组件、加校验和出错状态）
- join-answer.html：1 个输入控件（做成受控组件、加校验和出错状态）
- join-password.html：1 个输入控件（做成受控组件、加校验和出错状态）
- edit-team.html：6 个输入控件（做成受控组件、加校验和出错状态）
- onboarding-flow.html：1 段脚本（改成框架里的状态和事件）
- 悬停 / 聚焦 / 按下的样式 74 处：照搬，别丢。
- 有深色样式：在 `MaterialApp.darkTheme` 提供深色配色，用 `themeMode` 切换。

## 图片和字体

- `dsh-fonts/noto-sans-sc.woff2`、`dsh-fonts/noto-serif-sc.woff2`：复制进项目的静态资源目录（`assets/`，图片在 `flutter.assets` 登记）
- `dsh-fonts/` 里的 2 款是设计台字体库的字体（SIL OFL 1.1，可商用；中文只裁了常用 6763 字的网页版）：从官方渠道获取对应的 TTF / OTF 并在 `flutter.fonts` 登记：思源黑体（https://fonts.google.com/noto/specimen/Noto+Sans+SC）；思源宋体（https://fonts.google.com/noto/specimen/Noto+Serif+SC）。

## 做法和验收

1. 检查 SDK 后搭骨架。创建选定的目标目录（如果还未创建），进入该目录运行 `flutter create --project-name design_app .`。
2. 按主题、共用组件、页面的顺序实现，先复现设计稿的布局和状态，再接导航与交互。
3. 每做完一屏，运行 `flutter run -d web-server --web-port <端口> --no-web-resources-cdn`（离线本地加载 CanvasKit，避免国内 CDN 超时白屏），把该屏的本机地址填入 `compare_design` 的 `url`；改完代码后在终端按 `R` 热重启（或停掉重跑）再比对。也可将逻辑尺寸与设计稿一致的模拟器截图（如 390×844 用 iPhone 15 / 16）本机图片路径填入 `url`（比对工具会自动按比例缩放）。两种方式都用 `screen` 填设计文件名。
4. CanvasKit 的字体渲染可能略厚。对照差异图检查布局结构、组件对齐、字号和换行。交付时列出页面、运行命令和仍有差异的位置。

别做：改设计（配色、文案、布局）、加设计稿里没有的功能、引入新的 UI 组件库（项目已经在用的除外）。
