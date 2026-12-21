# UniLink · 日光会客厅 — Flutter App / Web

这是 `design/unilink-app` 的 Flutter 实现，依据
`design/unilink-app/handoff/HANDOFF.md` 生成。包含设计稿的全部 **36 屏**。

- Flutter 3.50.3 / Dart 3.14.3
- 依赖：`flutter_svg 2.6.0`
- 目标平台：Android、iOS、Web
- 逻辑画幅：390 × 844 CSS px，1:1 映射为 Flutter 逻辑像素

## 运行

```powershell
flutter pub get

# 本机 Web 预览（使用离线 CanvasKit 资源，避免 CDN 超时）
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357 --no-web-resources-cdn
```

然后打开 `http://127.0.0.1:7357/#/plaza` 等路由。路由使用 Flutter 默认 hash 策略。
窗口宽度大于 390 时会在中间显示 390 宽的画幅，小于 390 时适配为窗口宽度。

模拟器或实体机：`flutter run -d chrome`、`flutter run -d android` 或 `flutter run -d ios`。

## 路由（36 屏）

| 页面 | 路由 | 设计文件 |
| --- | --- | --- |
| 启动 | `/splash` | splash.html |
| 登录 | `/login` | login.html |
| 注册 | `/register` | register.html |
| 三页新手引导 | `/onboarding-flow` | onboarding-flow.html |
| 选标签引导 | `/onboarding` | onboarding.html |
| 广场 | `/plaza` | plaza.html |
| 推荐 | `/recommend` | recommend.html |
| 队伍 | `/teams` | teams.html |
| 消息 | `/messages` | messages.html |
| 我的会客厅 | `/me` | me.html |
| 陈野的主页 | `/profile` | profile.html |
| 队伍详情 | `/team-detail` | team-detail.html |
| 私聊 | `/chat` | chat.html |
| 群聊 | `/group-chat` | group-chat.html |
| 发布动态 | `/publish` | publish.html |
| 动态详情 | `/post-detail` | post-detail.html |
| 设置 | `/settings` | settings.html |
| 搜索 | `/search` | search.html |
| 发起队伍 | `/create-team` | create-team.html |
| 编辑资料 | `/edit-profile` | edit-profile.html |
| 我的动态 | `/my-posts` | my-posts.html |
| 我的点赞 | `/my-likes` | my-likes.html |
| 我的收藏 | `/my-favorites` | my-favorites.html |
| 好友 | `/friends` | friends.html |
| 好友申请 | `/friend-requests` | friend-requests.html |
| 黑名单 | `/blacklist` | blacklist.html |
| 举报 | `/report` | report.html |
| 修改密码 | `/change-password` | change-password.html |
| 我的队伍 | `/my-teams` | my-teams.html |
| 审批申请 | `/team-approvals` | team-approvals.html |
| 选择好友 | `/friend-picker` | friend-picker.html |
| 标签用户 | `/tag-users` | tag-users.html |
| 查看图片 | `/image-viewer` | image-viewer.html |
| 答题入队 | `/join-answer` | join-answer.html |
| 密码入队 | `/join-password` | join-password.html |
| 编辑队伍 | `/edit-team` | edit-team.html |

## 实现说明

- `lib/theme.dart`：把 `tokens.css` 的颜色、字体、圆角映射为 Flutter 主题；支持亮 / 暗两套会客厅光线。
- `lib/widgets/common.dart`：状态栏、底部导航、页面头、顶部导航、按钮、标签、头像、输入框、分段控件、列表卡、底部弹层、Toast 等共用组件。
- `lib/widgets/post_card.dart`：带胶带和纸面叠层的资料卡外壳、动态卡、示意封面。
- `lib/widgets/collection_widgets.dart`：点赞 / 收藏共用的卡片与队伍缩略图。
- `lib/screens/`：每屏一个 Dart 文件，路由集中在 `lib/main.dart`。
- `assets/icons/`：从设计稿 `icons.svg` 逐个导出的 48 个 SVG 图标。
- `assets/fonts/`：由设计稿 `dsh-fonts/*.woff2` 转换的静态 TTF 字重（Noto Sans SC / Noto Serif SC）。
- `assets/svgs/`：新手引导页的三张内联插画。

### 已接上的交互

- 新手引导：PageView 横滑、指示点、下一步 / 立即开启、末页进入选标签。
- 登录 / 注册：受控输入、格式校验、密码可见切换、注册后进入新手引导。
- 推荐：Flutter RefreshIndicator 下拉刷新，刷新后顶部插入新推荐并更新人数。
- 主 Tab、顶部返回、发布 / 加好友 / 筛选 / 退出 / 解除拉黑 / 发送申请等底部弹层。
- 搜索：关键词建议与用户 / 队伍 / 标签结果过滤。
- 好友：搜索过滤；好友申请：同意 / 婉拒 / 撤回及状态更新。
- 黑名单解除、举报原因必选与提交、修改密码校验。
- 队伍详情：点赞 / 收藏、加入确认、成员数更新、已加入后进入群聊。
- 聊天 / 群聊：发送消息、陌生人额度倒计时式提示、群聊图片气泡。
- 发布：字数统计、照片增删、可见范围切换、过期开关与日期字段。
- 收藏 / 点赞页：取消后移除条目与空态。
- 审批、评价、图片查看器：缩略图切换与说明更新。
- 「我的会客厅」：日光 / 夜色模式切换。

## 验证

- `flutter analyze`：无 error。
- `flutter test` 与 `flutter build web --no-web-resources-cdn`：通过。
- 全部 36 个路由用本机 `web-server` 启动，并用 `compare_design` 与设计稿对照过。
- 完成后用无头 Chrome 逐路由冷启动回归一遍：36 / 36 加载成功、运行时异常 0（390×844）。
- 首轮 36 屏设计稿对照的逐像素差异约 4.4%–28.8%；主要来自 CanvasKit 字体抗锯齿、
  个别行高与间距的近似，以及少数大图 / 封面重画。
- 首次对照时发现的布局问题（资料页按钮行、发布页 FieldLabel 约束、发起 / 编辑队伍的人数提示）
  已修复并重新验证。

### 第二轮优化记录（重点屏复测，390×844）

本轮没有新增功能，集中处理上一轮间距与字重宽度造成的换行 / 对齐差异：

- 资料卡 / 列表卡：`SectionTitle` 增加可配置间距，去掉多余的 10px 占位；
  「我的动态」删除与查看详情按钮高度从 44 调整为 28（抵消负外边距），
  收藏 / 点赞卡片的底部操作行同步收紧。
- 表单与标签：普通输入内边距调整为 13px，`FilterPill` 水平内边距加到 14px，
  修复新手引导第一排兴趣标签少放一个的问题。
- 推荐：补齐筛选摘要下方 10px 间距，并把「今天先给你挑的人」一行固定为设计稿的 34px 高；
  推荐理由正文微调字距，使三行换行位置与设计稿一致（-0.4px）。
  后续再按设计稿的 `.pr-list gap:24px` 把后续卡片间距从 10px 调到 24px（首卡保持 10px），
  第二张起整体下移 14px 与设计稿对齐，推荐差异进一步降到 **14.1%**。
- 标签用户：卡片内状态文案按设计稿宽度收紧字距（-0.8px），四张卡片不再多余换行。
- 发起队伍：封面标题改为设计稿的「一起 / 去走走？」两行。
- 好友行补足最小行高 72px。
- 发布动态：正文输入区从 5 行自适应高度改为设计稿的 128px 固定画布（`expands` + 顶对齐），
  卡片高度与下方照片 / 可见范围 / 过期开关整体对齐。
- 群聊：补齐顶部栏右侧 44px 占位前的 8px 间距；气泡最大宽度调整为 287px，
  16px 气泡文案收字距至 -0.4px 让断行位置与设计稿一致；消息日期与首条消息之间的
  CSS 外边距折叠按 14px（4+10）处理，整段消息上移 10px；发送按钮禁用时不再画按钮投影。
- 发起 / 编辑队伍：给 `UniTextField` 增加 `expands` 选项，用固定 104px 高的多行输入区
  承载「一句描述」（此前会随两行内容缩成约 76px，导致下方表单整体比设计稿高 28px）；
  同步修正人数提示间距 7px 和底部操作区间距 21px（gap 14 + margin-top 4 + padding-top 3）。
- 选标签引导：按设计稿补齐 `.pagebar` 顶部 4px，以及标题到进度条（17px）、
  进度条到说明（18px）、说明到计数条（18px）的垂直节奏；计数条与第一组标签之间
  按外边距折叠取 18px（原来第一组多 4px）；状态输入框标签与提示间距分别改为 8px / 7px。
  正文和标签整体下移后与设计稿对齐，差异从 24.3% 降到 7.9%。
- 登录：`.login-hero` 的 20px 底部外边距改为放在表单之前（此前误放在表单之后，令表单整体偏高 20px）；
  「忘记密码？」按钮按负外边距等效为 28px 行高，密码输入框前的间距补到 7px；
  提交按钮前间距 16px（gap 13 + margin-top 3）；注册链接行前间距 8px、
  链接上下内边距 12px 使其达到设计稿的 44px 行高。登录差异从 20.9% 降到 9.0%。
- 编辑资料：头像行 `margin-bottom:16px` 与「基本资料」`margin-top:22px` 在 CSS 中折叠为 22px，
  移除 Flutter 中多出来的 16px `SizedBox`，所有表单字段随之上移并与设计稿对齐；
  「调整标签」文字链接行高按负外边距取 28px；个性签名 textarea 改为 104px 固定高（`expands`）；
  当前状态提示间距改为 7px。编辑资料差异从 21.4% 降到 6.1%。
- 用户主页：按设计稿的基线把 hero 内上边距从 42 调到 59，并给姓名区补 12px 行盒落差；
  状态文案使用 `FittedBox` 保持设计稿的单行状态条（静态字重略宽时按比例微缩）；
  简介字距 -0.3px 对齐换行。用户主页差异从 17.2% 降到 12.1%。

重点屏复测结果（旧 → 新）：

| 页面 | 首轮 | 本轮 |
| --- | ---: | ---: |
| recommend | 28.8% | **14.1%** |
| onboarding | 27.9% | **7.9%** |
| my-posts | 27.5% | **8.6%** |
| settings | 25.9% | **12.1%** |
| tag-users | 25.1% | **11.4%** |
| register | 15.9% | **8.7%** |
| edit-profile | 25.3% | **6.1%** |
| my-likes | 16.5% | **7.8%** |
| my-favorites | 16.3% | **8.0%** |
| me | 13.5% | **12.7%** |
| profile | 17.6% | **12.1%** |
| publish | 24.0% | **16.9%** |
| group-chat | 24.3% | **14.6%** |
| create-team | 25.8% | **11.8%** |
| edit-team | 26.0% | **11.8%** |
| login | 17.4% | **9.0%** |

仍需继续的页面：`publish` 16.9%、`friends` 14.9%、`group-chat` 14.6%、
`recommend` 14.1%、`profile` 12.1%。App 端已没有逐像素差异超过 20% 的页面，
`friends` 本轮略高于首轮，
主要来自输入框内边距 / 字体行高的敏感波动，留待下一轮逐屏处理。
管理后台 7 屏的结果保留在其各自的 README 中（已收尾到 4.3%–8.9%）。

## 已知未做到位的地方

- 部分表单只做了主要校验和 Toast，未持久化到后端或本地数据库。
- 设计稿中的少量细节交互（例如完整的筛选人群结果、图片上传、头像更换）仍为演示提示。
- 字体使用静态 TTF 字重代替原始可变字体，Windows / 浏览器 CanvasKit 下的字重与字形宽度略有差异。
- compare_design 的逐像素 3% 目标尚未全面达到；详见上方验证描述。
