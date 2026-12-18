# AGENTS.md

本文件是 AI 编码代理的入口。规则在这里只给一行结论，展开与理由在
[docs/architecture.md](docs/architecture.md) 与 [docs/ui.md](docs/ui.md)。

## 开始之前

先读 [docs/architecture.md](docs/architecture.md)：平台边界、分层、核心设计、门户行为、迁移阶段与
验收闸门都在那里。要动界面时再读 [docs/ui.md](docs/ui.md)。本文件不复述架构，只约束行为。

## 当前状态

- 目标：纯 Dart 跨平台（Android / Windows / Linux / macOS），**不含 iOS**，界面与 FlClash 对齐。
- `lib/` 现有 63 个 Dart 文件；最大单文件是 `core/portal/portal_client.dart`（528 行），
  `core/` 之外最大的是 `views/shell/app_sidebar.dart`（212 行）。
- 迁移 **P0、P1、P2、P3 已完成**：Flutter 3.50.x / Dart 3.14.x；`flutter test` 19 个文件、85 个用例全绿；
  P1、P2 的旧 golden 已由 P3 的 4 张状态页 golden 接替。
- `core/`、`common/`、`models/`、`providers/`、`views/`、`ui/`、`enum/` 均已建立，目录已定型，
  **不要预建空目录**；状态、设置、记录三页分别配 `views/status/`、`views/settings/` 分组。
- `linux/` 已生成；`ios/` 已删除；`windows-lite/` 已移除。
- `.github/workflows/ci.yml` 是唯一 workflow：`version` 校验 tag 并生成版本号，`analyze` 含
  `dart format` 检查，`test` 在 Windows 跑全量用例，非 tag 的 push / PR 编译三平台 debug 版，
  `workflow_dispatch` 与 `v*` 标签构建四平台发布包（macOS 分 x64 / arm64），tag Release 先过全部校验。
- `flutter analyze` 当前基线是 38 条 `material.dart` 弃用 info（每个 import 一条）；不要用 `ignore`
  掩盖，也不要擅自迁移。

## 最高优先级规则

- **没有可运行的 `flutter test`，不改 `lib/`。** 先跑通基线；不能验证的 Dart 改动一律不写。
- **一次只推进一个阶段**（P0→P4）。一个阶段按逻辑分 2–3 个提交，每个提交都能独立通过
  `flutter analyze` 与相关测试，不夹带下一阶段的改动。
- **P1、P2 期间 golden 必须逐字节不变。** P0 已按 Flutter 3.50.2 重生成基线（旧图只差字形抗锯齿）；
  P1 只做视图之下的提取，P2 只做状态层与文件切分，两张图都不得变。P3 已重生成 4 张状态页 golden，
  之后除非视觉规范变更，不再更新。
- **门户行为是实测结论，不是推测。** 下列结论不得为了"简化"而删改：
  `status=1` 仍需以 `logout` 页 `si` 复核；PC 端在线时登录页仍渲染表单；
  移动端需 `pagetype=login` 重新请求；换绑 124 只消耗一次；门户有 5 秒频率限制。
  `account_type` 可能同时有隐藏域和下拉框，浏览器两个都提交（按 `parseFieldValues` 顺序发）；
  蚌埠学院（`BBXYM8`）的 `logout` 页未认证时只回 `错误 3A不在线!`，在线判定要看移动端登录页；
  限流可能是数字 `data=102` 而不是中文文案。
- **纯 Dart 边界。** 平台目录只放 Flutter 默认 runner，不写自定义 C++/Swift/Kotlin，不改窗口过程。
  平台差异只允许出现在 `core/platform/` 与 `views/shell/` 的断点里。
- **不新增平台插件。** 现有 `path_provider`、`url_launcher` 是仅有的两个，只允许 `core/platform/`
  引用；业务代码不出现 `Platform.isWindows` 之类的分支。
- **不引入状态管理 / UI 框架**（Riverpod、provider、bloc、prism_ui、flutter_svg）。`AppScope` 的
  存在就是为了不引入 Riverpod；新增依赖前先改 `docs/architecture.md` 的「依赖政策」与本文件。
- **配置目录通过构造注入**：`AppController.production(configDirOverride:)` 是测试缝，
  `widget_test`/`screenshot_test` 依赖它；不要改成全局静态变量。
- **不得放宽测试断言来让改动通过。** `rebind_flow_test`、`mobile_switch_test` 用真实 `HttpServer`
  模拟门户，改 `AuthService` 必须让它们原样通过。

## 代码放哪

| 要加的东西 | 目录 | 约束 |
| --- | --- | --- |
| 布局、交互、页面 | `views/` | 只读状态、只发动作，不含 HTTP/存储调用 |
| 状态与动作编排 | `providers/` | 不出现 `BuildContext` |
| 门户协议、HTTP、认证流程、持久化 | `core/` | 不 import `material.dart` |
| 配置目录、打开链接 | `core/platform/` | 唯一允许引用插件的目录 |
| 纯函数（日志、异常映射、格式化、取消、串行队列） | `common/` | 只依赖 `dart:*` 与 `foundation` |
| 不可变数据 | `models/` | `copyWith` + `fromJson` 容错 |
| 跨层枚举 | `enum/` | 只有值，没有逻辑 |
| 设计令牌、主题、通用组件 | `ui/` | 只依赖 Flutter SDK；规则见 `docs/ui.md` |

依赖方向单向：`views → providers → core → common`，`models` 被引用但不引用他人。

## 界面

- 视觉规则以 [docs/ui.md](docs/ui.md) 为准：四档表面层级、超椭圆圆角、`AppTextStyle`、
  桌面侧栏 + 移动底部导航（断点 600 / 840）。
- `views/` 里**不写** `Color(0x…)`、`Colors.*`、渐变，也不直接写 `TextStyle(fontSize: …)`；
  颜色、字号、圆角一律从 `ui/theme/*` 取。
- 一个屏幕一个主操作；颜色只表示状态与主操作，不用来装饰页面结构。
- 进度与结果分离：`LoginStage` 只影响按钮文案与转圈，不得把整张卡片染成错误色。

## 注释

- 只写代码说不出的：门户约束、平台差异、协议字段来源、数值出处。
- 不叙述改动、不复述代码、不留注释掉的代码。
- 门户行为与协议约束以 `core/auth_service.dart`、`core/portal/*` 与 `docs/architecture.md` 的长注释为准；
  迁移或重构时**原样带走**，不要压缩。状态页的换绑/切换对话框文案也是行为约定的一部分。
- FlClash 的 5% 注释密度阈值**不适用本仓库**，不要照搬。

## 测试

```bash
flutter pub get
flutter test                         # 全部
flutter test test/mobile_switch_test.dart   # 单个
flutter test --update-goldens test/screenshot_test.dart   # 视觉规范变更时
flutter analyze
```

`flutter analyze` 的 `material.dart` 弃用 info 是已知基线（每个 import 一条，当前 38 条）；不要加
`// ignore`，也不要擅自引入 `material_ui`。

新增逻辑至少覆盖：`Settings.fromJson` 缺字段/脏数据、仓储原子写与损坏恢复、
`LoginOutcome` 的穷尽 switch、`CancelToken` 幂等、`LoginStage` 与结局分离。P3 已补断点、主题、
格式化测试（清单见 `docs/architecture.md`）。`core/` 之外按
250 行/文件控制；当前最长页面文件是 `views/shell/app_sidebar.dart`（212 行）。

## 提交

- Conventional Commits：`feat:`、`fix:`、`refactor:`、`docs:`、`test:`、`chore:`。
- 一次提交对应一个阶段或一个独立修复；文档与代码分开提交。
- 不写任何 AI 署名 trailer。
- 不提交 `build/`、`.dart_tool/`、`publish/` 等构建产物。

## 禁止

- 用 `print()`；用 `debugPrint` 或 `common/app_log.dart`（P2 落地前用 `debugPrint`）。
- 在 `views/` 里直接读写 `settings.json` 或构造 `HttpClient`。
- 在 `AuthService` 里新增对 `BuildContext`、对话框或 `setState` 的依赖。
- 把 `wlanacname`、`account_type`、`device_type` 之类协议参数写死在多个文件里；它们只属于 `core/`。
- 为 iOS 写代码、保留 iOS 专用分支，或新增自定义原生代码。
- 顺手重构无关文件、调整无关格式。
