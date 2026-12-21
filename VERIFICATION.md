# UniLink · App 与管理后台视觉优化交付记录

日期：2026-12-18　范围：`unilink-app-code`（36 屏）＋ `unilink-admin-code`（7 屏）

本轮目标不是新增功能，而是在已完成的设计稿转 Flutter 工程上继续做视觉细节还原、
复测重点屏，并对两套工程做最终构建与路由级回归。

## 最终验证

| 项目 | App | 管理后台 |
| --- | --- | --- |
| `flutter analyze` | 0 error | 0 error |
| `flutter test` | 通过（1/1） | 通过（1/1） |
| `flutter build web --no-web-resources-cdn` | 通过 | 通过 |
| 逐路由冷启动冒烟 | **36 / 36，运行时异常 0**（390×844） | **7 / 7，运行时异常 0**（1440×900，生产构建） |

冒烟使用无头 Chrome，通过 CDP 监听 `Runtime.exceptionThrown` 和 `Log.entryAdded`。
原始结果：

- [verification/app-smoke.json](verification/app-smoke.json)
- [verification/admin-smoke.json](verification/admin-smoke.json)

> 说明：冒烟覆盖的是“路由可加载、页面可渲染、无运行时异常”；表单校验、Toast、
> 举报 / 下架的确认流程等业务交互仍为演示级实现，未接后端或持久化。

## App（36 屏）

首轮全量对照范围约为 4.4%–28.8%。本轮对重点屏及受影响页面逐一复测，
主要屏的最终逐像素差异如下（`compare_design`，390×844）：

| 页面 | 首轮 | 最终 |
| --- | ---: | ---: |
| onboarding | 27.9% | 7.9% |
| my-posts | 27.5% | 8.6% |
| settings | 25.9% | 12.1% |
| tag-users | 25.1% | 11.4% |
| register | 15.9% | 8.7% |
| edit-profile | 25.3% | 6.1% |
| my-likes | 16.5% | 7.8% |
| my-favorites | 16.3% | 8.0% |
| me | 13.5% | 12.7% |
| profile | 17.6% | 12.1% |
| publish | 24.0% | 16.9% |
| group-chat | 24.3% | 14.6% |
| create-team | 25.8% | 11.8% |
| edit-team | 26.0% | 11.8% |
| login | 17.4% | 9.0% |
| recommend | 28.8% | 14.1% |

本轮主要修复（完整说明见 [App README](unilink-app-code/README.md)）：

- **CSS 外边距折叠 / 多余间隔**：onboarding、edit-profile、group-chat、recommend 等
  多处 Flutter 把 CSS 会折叠的 margin 相加，导致整段内容偏移 10–16px；按设计稿节奏校正后差异大幅下降。
- **textarea 高度**：`UniTextField` 新增 `expands`；发起 / 编辑队伍的描述固定 104px，
  发布动态正文固定 128px，不再随内容缩高。
- **表格 / 卡片对齐**：推荐卡间距 24px；引导页各段间距；登录 hero、忘记密码按钮负外边距；
  用户主页状态条保持单行。
- **字距与字体宽度**：对推荐理由、标签用户状态、群聊气泡、用户主页简介等 16px 正文
  做小幅字距修正，弥补静态 TTF 与设计稿可变字体的行宽差，让断行位置对齐。

仍需继续的页面（未全部达到 3% 逐像素阈值）：
`publish` 16.9%、`friends` 14.9%、`group-chat` 14.6%、`recommend` 14.1%、`profile` 12.1%。
其余未复测的屏保留首轮结果。剩余差异主要来自 CanvasKit 字体抗锯齿、字体字重渲染差，
以及封面 / 插画 / 示意图片的重新绘制。

## 管理后台（7 屏）

最终逐像素差异（`compare_design`，1440×900）：

| 页面 | 首轮 | 最终 |
| --- | ---: | ---: |
| index | 9.7% | 8.9% |
| login | 6.1% | 6.1% |
| reports | 6.9% | 5.1% |
| users | 8.7% | 5.7% |
| posts | 11.6% | 6.9% |
| teams | 10.3% | 6.1% |
| tags | 5.9% | 4.3% |

最终范围 **4.3%–8.9%**。主要修复（完整说明见 [管理后台 README](unilink-admin-code/README.md)）：

- 用无头 Chrome 读取设计稿 DOM 的真实列宽，5 个列表页改为按设计宽度比例的弹性列；
- 表头行高按设计稿调整为 1.55；
- 概览页「今天的节奏」补上 `.day-pulse` 外层 17/18/16px 内边距。

剩余差异主要来自 CanvasKit 字体抗锯齿、概览页旋转便签的换行与旋转，以及登录页版式细节。

## 当前预览与复现

```powershell
cd "C:\Users\zhangzhl7\Desktop\UniLink - Social App\unilink-app-code"
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 7357 --no-web-resources-cdn
# http://localhost:7357/#/plaza

cd "C:\Users\zhangzhl7\Desktop\UniLink - Social App\unilink-admin-code"
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 7357 --no-web-resources-cdn
# http://localhost:7357/#/
```

两个工程共用 7357 端口，切换时先停掉旧进程。当前会话最终保留 App 的预览。

## 其它说明

- 未修改 `design/unilink-app` 与 `design/unilink-admin` 的 HTML/CSS/JS。
- 两套工程均为独立 Flutter 子项目，互不覆盖。
- 未实现真实后端、权限、持久化、上传等上线能力；它们属于界面还原之后的开发阶段。
