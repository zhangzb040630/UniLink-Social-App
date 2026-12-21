# 交接：unilink-admin → Flutter（Dart，跨端 App / Web）

> 给写代码的模型看：照这份把设计稿做成真页面。设计稿就是源码——每屏一个 HTML，样式在 tokens.css 等样式表里；元素上的行内 `style="…"` 多半是用户在工作台里手调的，值以它为准（做成组件时并进组件的样式）。先读源文件（现在的，别照你之前写过的内容），截图只用来对照，别凭截图猜数值。

## 做什么

- 设计目录：`C:\Users\zhangzhl7\Desktop\UniLink - Social App\design\unilink-admin`（7 屏，web 1440×900）
- 响应式设备（CSS px）：1440x900。同一屏适配所选设备，逐个检查滚动、换行和导航。
- 做到：`C:\Users\zhangzhl7\Desktop\UniLink - Social App`（在此目录下建 Flutter 子项目）
- 框架：Flutter（Dart，跨端 App / Web）
- 生成时间：2026-12-18 18:31（UTC+8）

## 做成 Flutter

- 先运行 `flutter --version`。本机没有 Flutter SDK 时，停下并告知用户。
- 设计稿 CSS px 按 1:1 映射为 Flutter 逻辑像素；文本行高配合 `TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even)` 对齐 CSS 垂直居中。页面放在 `lib/screens/`，照下表在 `MaterialApp.routes` 登记，共用组件放在 `lib/widgets/`。
- `icons.svg` 里的每个 `<symbol>` 单独导出为 SVG，保留 `viewBox`。先运行 `flutter pub add flutter_svg`，用 `SvgPicture.asset` 显示并在 `pubspec.yaml` 的 `flutter.assets` 登记。自定义字体及中文字体用 TTF / OTF 在 `flutter.fonts` 登记并设为 `ThemeData.fontFamily`，避免离线 CanvasKit 回退字体缺失或显示方块。

## 屏幕和路由

| 屏 | 设计文件 | 建议路由 | 截图（handoff/shots/） | 跳到 |
| --- | --- | --- | --- | --- |
| 管理员登录 · UniLink | login.html | `/login` | login-1.jpg、login-mobile.jpg | — |
| 概览 · UniLink 管理后台 | index.html | `/` | index-1.jpg、index-2.jpg、index-mobile.jpg | reports、users、posts、teams、tags、login |
| 举报管理 · UniLink 管理后台 | reports.html | `/reports` | reports-1.jpg、reports-mobile.jpg | index、users、posts、teams、tags、login |
| 用户管理 · UniLink 管理后台 | users.html | `/users` | users-1.jpg、users-mobile.jpg | index、reports、posts、teams、tags、login |
| 动态管理 · UniLink 管理后台 | posts.html | `/posts` | posts-1.jpg、posts-mobile.jpg | index、reports、users、teams、tags、login |
| 队伍管理 · UniLink 管理后台 | teams.html | `/teams` | teams-1.jpg、teams-mobile.jpg | index、reports、users、posts、tags、login |
| 标签管理 · UniLink 管理后台 | tags.html | `/tags` | tags-1.jpg、tags-mobile.jpg | index、reports、users、posts、teams、login |

## 设计变量

`tokens.css` 里 51 个变量（颜色 14 个：`--avatar-cobalt: #2348d8`、`--avatar-cobalt-ink: #ffffff`、`--avatar-sun: #ffd34e`、`--avatar-sun-ink: #17223b`、`--avatar-coral: #b64f35`、`--avatar-coral-ink: #fff9ed`、`--avatar-sage: #2f7d63`、`--avatar-sage-ink: #fff9ed`、`--avatar-indigo: #5d59c9`、`--avatar-indigo-ink: #fff9ed` …）。

- 将 `tokens.css` 映射到 `lib/theme/tokens.dart`，用 `ThemeData`、`ColorScheme` 和 `TextTheme` 统一颜色和文字样式，间距、圆角和阴影用共用常量。
- 别的样式表：`admin.css`（照实际用到的值映射到组件和主题）

## 几屏共用的部分（做成组件）

- `.btn`：7 屏都有（login、index、reports、users、posts、teams、tags）→ `Btn` 组件
- `.admin-shell`：6 屏都有（index、reports、users、posts、teams、tags）→ `AdminShell` 组件
- `.content`：6 屏都有（index、reports、users、posts、teams、tags）→ `Content` 组件
- `.crumbs`：6 屏都有（index、reports、users、posts、teams、tags）→ `Crumbs` 组件
- `.is-active`：6 屏都有（index、reports、users、posts、teams、tags）→ `IsActive` 组件
- `.main`：6 屏都有（index、reports、users、posts、teams、tags）→ `Main` 组件
- `.page-head`：6 屏都有（index、reports、users、posts、teams、tags）→ `PageHead` 组件
- `.panel`：6 屏都有（index、reports、users、posts、teams、tags）→ `Panel` 组件
- `.side-admin`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideAdmin` 组件
- `.side-brand`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideBrand` 组件
- `.side-foot`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideFoot` 组件
- `.side-logout`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideLogout` 组件
- `.side-nav`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideNav` 组件
- `.side-note`：6 屏都有（index、reports、users、posts、teams、tags）→ `SideNote` 组件

## 交互和状态

- login.html：2 个输入控件（做成受控组件、加校验和出错状态）
- reports.html：4 个输入控件（做成受控组件、加校验和出错状态）
- users.html：1 个输入控件（做成受控组件、加校验和出错状态）
- posts.html：1 个输入控件（做成受控组件、加校验和出错状态）
- teams.html：1 个输入控件（做成受控组件、加校验和出错状态）
- 悬停 / 聚焦 / 按下的样式 24 处：照搬，别丢。
- 有深色样式：在 `MaterialApp.darkTheme` 提供深色配色，用 `themeMode` 切换。

## 图片和字体

- `dsh-fonts/noto-sans-sc.woff2`、`dsh-fonts/noto-serif-sc.woff2`：复制进项目的静态资源目录（`assets/`，图片在 `flutter.assets` 登记）
- `dsh-fonts/` 里的 2 款是设计台字体库的字体（SIL OFL 1.1，可商用；中文只裁了常用 6763 字的网页版）：从官方渠道获取对应的 TTF / OTF 并在 `flutter.fonts` 登记：思源黑体（https://fonts.google.com/noto/specimen/Noto+Sans+SC）；思源宋体（https://fonts.google.com/noto/specimen/Noto+Serif+SC）。

## 做法和验收

1. 检查 SDK 后搭骨架。在 `C:\Users\zhangzhl7\Desktop\UniLink - Social App` 下新建独立 Flutter 子项目，例如运行 `flutter create flutter_app`。
2. 按主题、共用组件、页面的顺序实现，先复现设计稿的布局和状态，再接导航与交互。
3. 每做完一屏，运行 `flutter run -d web-server --web-port <端口> --no-web-resources-cdn`（离线本地加载 CanvasKit，避免国内 CDN 超时白屏），把该屏的本机地址填入 `compare_design` 的 `url`；改完代码后在终端按 `R` 热重启（或停掉重跑）再比对。也可将逻辑尺寸与设计稿一致的模拟器截图（如 390×844 用 iPhone 15 / 16）本机图片路径填入 `url`（比对工具会自动按比例缩放）。两种方式都用 `screen` 填设计文件名。
4. CanvasKit 的字体渲染可能略厚。对照差异图检查布局结构、组件对齐、字号和换行。交付时列出页面、运行命令和仍有差异的位置。

别做：改设计（配色、文案、布局）、加设计稿里没有的功能、引入新的 UI 组件库（项目已经在用的除外）。
