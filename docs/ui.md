# 界面与主题

本文定义 BBUWIFI 的视觉系统与页面结构。材质统一为液态玻璃（Liquid Glass）：页面背景是一层低强度
光场，卡片、侧栏、底部导航与对话框都是磨砂玻璃，靠模糊、1px 镜面描边与顶部反光分层。

玻璃参数集中在 `lib/ui/glass.dart` 的 `GlassSpec` / `GlassPanel` / `GlassBackdrop`：视图层只引用它们，
不自己写模糊半径、描边色或高光强度。

对齐的是**可观察的设计语言**，不是 FlClash 的内部实现。不搬的部分见「与 FlClash 的差异」。

## 原则

1. **玻璃分层，不描重边框。** 分层靠「模糊 + 半透明填充 + 1px 镜面描边（顶部亮、底部收）」实现；
   边框只在焦点态、输入框和窗口分隔线上加粗。
2. **颜色只表示状态和唯一主操作。** 页面结构用中性色；选中、在线、失败、主按钮才出现主色/状态色。
3. **大圆角超椭圆。** 卡片、输入框、按钮统一用 `RoundedSuperellipseBorder`，不用普通圆角矩形。
4. **渐变只限镜面反光。** 允许玻璃顶部的白色反光带与背景光场（强度 ≤ 18%）；不做装饰性彩色渐变、
   不做大色块，品牌色仍收敛为 seed。
5. **一个屏幕一个主操作。** 状态页是认证/停止；设置页是保存；记录页是清空/复制。
6. **桌面侧栏 + 标题栏，移动端底部导航。** 断点与 FlClash 相同：600 / 840。

## 设计令牌

### 颜色

默认 seed 用 FlClash 的 iOS 蓝 `0xFF007AFF`；品牌金 `0xFFF3D223` 保留为预设。
浅色/深色都由 seed 生成，结构色保持近灰，只有主色和状态色带彩度。

```dart
ColorScheme.fromSeed(
  seedColor: seed,
  brightness: brightness,
  dynamicSchemeVariant: DynamicSchemeVariant.content, // vivid
);
```

`AppColorStyle`（定义在 `enum/`）与 Flutter 变体的映射：

| 风格 | Flutter 变体 | 说明 |
| --- | --- | --- |
| `vivid`（默认） | `content` | 主色取 seed，表面近灰 |
| `tinted` | `content` + 表面低彩度着色 | 表面带 seed 色相，彩度上限 10 |
| `soft` | `tonalSpot` | 主色被 Material 柔化 |
| `monochrome` | `monochrome` | 全灰 |

表面层级（与 FlClash 的 `SurfaceLevel` 一致）：

| 层级 | 浅色 | 深色 | 用途 |
| --- | --- | --- | --- |
| `page` | `surfaceContainer` | `surface` | 页面背景、sheet |
| `card` | `surfaceBright` | `surfaceContainer` | 卡片、分组行、浅色浮动层 |
| `block` | `surfaceContainer` | `surfaceContainerHigh` | 卡片内的分段、tile、well |
| `inset` | `surfaceContainerHighest` | `surfaceContainerHighest` | block 内的小标记、badge、track |

深色表面目标色阶为 6 / 15 / 21 / 27（page / card / block / inset），比 Material 默认更拉开。
`fromSeed` 输出的四档接近但不等，落地时对 `surface` / `surfaceContainer` / `surfaceContainerHigh` /
`surfaceContainerHighest` 做 tone 覆盖，以 golden 为准。

状态色固定，不跟 seed 漂移：

| 状态 | 浅色 | 深色 | 用法 |
| --- | --- | --- | --- |
| success | `#4CAF50` tone 40 | tone 80 | 在线、成功文本/图标 |
| successContainer | tone 90 | tone 30 | 状态 chip 背景 |
| warning | `#FF9800` tone 40 | tone 80 | 未认证、提醒 |
| warningContainer | tone 90 | tone 30 | 状态 chip 背景 |
| error | `ColorScheme.error` | `ColorScheme.error` | 失败、危险操作 |

`pureBlack` 只影响深色：`surface` / `surfaceDim` / `surfaceContainerLowest` 压到纯黑，
其余容器按 page 的 tone 差整体下移。

**禁止**在 `ui/` 之外写 `Color(0x…)`、`Colors.*` 或渐变。所有颜色从 `ColorScheme` 或
`ui/theme/color.dart` 的扩展取。

### 字体

字号采用 FlClash 的 `AppTextStyle`（iOS Dynamic Type 默认档，1 dp = 1 pt）：

| 样式 | 字号 / 行高 | 字重 |
| --- | --- | --- |
| `display` | 40 / 44 | w700 |
| `largeTitle` | 34 / 41 | w700 |
| `title1` | 28 / 34 | w700 |
| `pageTitle` | 24 / 30 | w600 |
| `title2` | 22 / 28 | w700 |
| `title3` | 20 / 25 | w400 |
| `headline` | 17 / 22 | w600 |
| `body` | 17 / 22 | w400 |
| `callout` | 16 / 21 | w400 |
| `subheadline` | 15 / 20 | w400 |
| `footnote` | 13 / 18 | w400 |
| `caption1` | 12 / 16 | w400 |
| `caption2` | 11 / 13 | w400 |

系统字体：**不指定 `fontFamily`**，各平台用默认（Windows `Segoe UI`、macOS SF Pro、Android `Roboto`、
Linux 由 fontconfig 决定）。不再指定 `MiSans`，也不随包分发界面字体。

日志、时间戳、协议值用 `JetBrainsMono`，随包放在 `assets/fonts/JetBrainsMono-Regular.ttf`。
数字（在线时长、流量、计数）用 tabular figures。

### 圆角与形状

```dart
abstract final class AppCorner {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 28.0;
  static const listGroup = 26.0;
  static const alert = 34.0;
  static const full = 1000.0;
}

/// 超出 AppCorner 档位：dashboard 卡片比任何面板都高，保留更大的圆角。
abstract final class CardCorner {
  static const desktop = 32.0;
  static const mobile = 34.0;
  static const block = 20.0;
  static const mobileBlock = 22.0;
  static const badge = 14.0;
}
```

| 对象 | 圆角 |
| --- | --- |
| 桌面 dashboard 卡片 | 32 |
| 移动端 dashboard 卡片 | 34 |
| 卡片内 block / tile | 20 / 22 |
| 分组列表 | 26 |
| 对话框 | 34 |
| 输入框 | 16 |
| 胶囊 / chip | `full` |

全部用 `RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(r))`。
`BorderRadius.circular` 只作为超椭圆的半径参数，不要退回 `RoundedRectangleBorder`。

输入框规则：

- 单独出现在页面上：描边，`AppInputBorder`，圆角 16，聚焦才显示主色边。
- 在分组卡片内：无描边、无填充，作为 `SettingRow` 的尾部；聚焦才出现 2 dp 主色环。

### 间距、阴影与分隔线

- 基准 4；常用 8 / 12 / 16 / 20 / 24 / 32。
- 页面内边距：桌面 `16, 24, 24, 24`；移动端 `16` 四边（底部加导航栏高度）。
- 卡片间距：移动 8，紧凑桌面 12，桌面 16。
- 内容最大宽度：桌面 960，紧凑桌面 720，移动端铺满。
- 阴影只给浮动层（对话框、菜单、移动导航栏）和 dashboard 卡片；滚动列表里的卡片不加阴影。
- 分隔线用 `onSurface` 14% 透明度，不用 `outlineVariant`。

## 壳层

断点与 FlClash 相同：

| 宽度 | 形态 | 导航 |
| --- | --- | --- |
| `<= 600` | 手机 | 底部导航栏，64 高 |
| `601–840` | 紧凑桌面 | 48 宽图标侧栏，无文字标签 |
| `> 840` | 桌面 | 220 宽侧栏，图标 + 文字 |

桌面侧栏：

- 填充 `chromeSurface`：浅色 `surfaceContainerHighest`，深色 `surfaceContainerLow`。
- 内侧边缘一条 `onSurface` 14% 分隔线。
- 选中项保持中性填充，左侧 3 dp 主色指示条；不整行铺主色。
- 顶部留窗口控制区；底部放主题/关于入口。

移动端底部导航：

- 使用 Material 3 `NavigationBar`，高度 64，三栏：状态 / 设置 / 记录。
- 指示器用比导航栏高一档的中性色；选中图标用主色。
- 不做浮动 dock、不做果冻/磁吸动效；滚动内容在导航栏下留出安全区。

页面标题：

- `pageTitle` 24/30 w600，左对齐；右侧最多两个图标动作。
- 桌面标题栏高 56，内容顶部再留 16；移动端标题栏高 52，内容顶部再留 8。
- 标题栏不画底色，跟随页面；滚动时也不加阴影。

## 页面

### 状态（默认页）

桌面（`> 840`）两栏：左 2/3，右 1/3；`<= 840` 单栏，最大宽度 720。

左栏：

1. **状态 Hero 卡片**（32/34 圆角，`card` 层）：
   - 顶部：状态 chip（已认证 / 未认证 / 检测中 / 状态未知）+ 账号。
   - 中部：在线时长、当前设备、服务器地址（`footnote`，`onSurfaceVariant`）。
   - 底部：主操作按钮（56 高，`primary` 填充）「一键认证 / 停止认证」；
     次操作「检查状态」为 tonal 按钮，不抢主色。
   - 进度只改变按钮文案与转圈，不把整张卡片染成错误色。
2. **最近记录**：最近 3 条，行内状态点 + 时间 + 设备 chip + 消息；右上角「查看全部」。
3. **连接提示**：未连接校园 WiFi 时，Hero 卡片下方一条 `warningContainer` 提示，不弹窗。

右栏：

1. **当前设备**：5 个预设的紧凑列表，选中项用主色勾选标记，不铺主色。
2. **网络**：服务器、AC 名称、UA 摘要；只读，点击进入设置。

### 设置

单栏，最大宽度 720。分组顺序：

1. **账号**：上网账号、密码、记住账号密码。
2. **认证设备**：5 个预设 + 自定义 UA（选中「自定义」时才展开输入框）。
3. **网络**：服务器地址、AC 名称。
4. **外观**：主题模式（跟随系统 / 浅色 / 深色）、主色、纯黑、色彩风格。
5. **关于**：版本、GitHub 仓库、免责声明。

分组用 `AppCard` + `SettingRow`：标题在左，控件在右；行间用 14% 分隔线，不画整张卡片的边框。
输入框在行内是裸的，聚焦才出现主色环。

### 记录

最大宽度 960。顶部标题栏右侧放「复制」「清空」。列表为一张分组卡片：

- 每行：状态点（success/error）、`JetBrainsMono` 时间、设备 chip、消息（最多两行）。
- 空状态：居中图标 + 「暂无认证记录」+ 一句说明。
- 最多显示 50 条；不提供筛选、搜索、导出（日志上限本来就小）。

### 对话框

- 换绑确认、已在线切换确认：`alert` 圆角 34，标题 `headline`，正文 `subheadline`。
- 按钮为胶囊：取消在左，确认在右；确认用 `primary` 填充。
- 危险操作（清空记录、退出）用 `AppColors.destructive`（iOS 红 `#FF3B30`），不用 `error`。
- 不使用全宽底部按钮条；按钮在对话框内右对齐。

### 通知

- SnackBar 浮在底部导航之上，`card`/`block` 填充，圆角 16，最多两行。
- 不用整宽贴底横幅；错误与成功都用同一种形状，只换状态色。

## 组件清单

放在 `ui/components/`，全部只依赖 `ui/` 令牌与 Flutter SDK：

| 组件 | 职责 |
| --- | --- |
| `PageScaffold` | 标题栏、内容内边距、底部导航安全区 |
| `AppCard` | `SurfaceScope` + 卡片填充 + 超椭圆 + 可选按压 |
| `SectionHeader` | 分组标题 + 说明，不带彩色图标底 |
| `StatusChip` | success / warning / error 三态胶囊 |
| `PrimaryAction` | 56 高主按钮，带进度态 |
| `SettingRow` | 标题、副标题、尾部控件、分隔线 |
| `AppTextField` | 行内裸输入 / 独立描边输入两种形态 |
| `AppSwitch` | 统一主色与触控尺寸 |
| `LogRow` | 状态点、等宽时间、设备 chip、消息 |
| `EmptyState` | 图标 + 标题 + 说明 |
| `AppDialog` | 34 圆角、胶囊按钮、危险色 |

图标统一用 Material `Icons.*_rounded`，在 `ui/icons.dart` 做一次语义映射；不引入图标字体或 SVG 包。

## 交互

- 可按压表面：按下 10% `onSurface` ink，200 ms 淡入；悬停 4%；不缩放。
- 按钮：按下淡到 75%（浅色）或混 20% 白（深色）；释放 250 ms 恢复。
- 焦点：2 dp 主色环，只在键盘/遥控器移动焦点时出现；鼠标点击不画。
- 主题切换：`AnimatedTheme` 200 ms；不做整页重建动画。
- 页面切换：桌面直接切换；移动端用 Material 3 默认过渡，不做滑动页签。
- 尊重 `MediaQuery.textScaler`；字号放大后卡片高度自适应，不裁切。

## 与 FlClash 的差异

以下是有意不搬的部分，避免为了“完全一样”引入大段代码或新依赖：

| 不搬 | 原因 |
| --- | --- |
| HCT 调色实现（`prism_ui/lib/color.dart` + `hct/`） | 数千行；用 `ColorScheme.fromSeed` + 角色覆盖达到同一观感，golden 校准 |
| `dynamic_color` / Material You | 需要新依赖与平台取色；依赖政策不引入 |
| Liquid Glass / 侧栏模糊 | 需要平台合成与额外渲染；当前用不透明表面 |
| 果冻/磁吸浮动 dock | 动效复杂，收益低；用标准 `NavigationBar` |
| Dashboard 编辑、连接表格、代理图表 | giwifi 没有这些数据 |
| Twemoji、l10n、字体选择器 | 纯中文工具，界面字体跟随系统 |
| 自定义窗口标题栏 / 托盘 | 需要 `window_manager` 等插件与平台代码；保留系统窗口边框 |
| `prism_ui` / `flutter_svg` / Riverpod | 与依赖政策冲突（不新增插件、不引入 UI 框架）；组件在 `ui/` 内实现 |

默认 seed 定为 FlClash 蓝 `0xFF007AFF`；品牌金 `0xFFF3D223` 作为预设保留，改 `Settings.seedColor`
即可切换，其余令牌不变。

## 落地映射

| 文件 | 内容 |
| --- | --- |
| `ui/theme/color.dart` | seed、`AppColorStyle` → `DynamicSchemeVariant`、`pureBlack`、状态色扩展 |
| `ui/theme/typography.dart` | `AppTextStyle`、等宽字体、tabular figures |
| `ui/theme/shape.dart` | `AppCorner`、`AppShape`、`AppInputBorder` |
| `ui/theme/theme.dart` | `buildTheme({brightness, seed, colorStyle, pureBlack, fontFamily})` |
| `ui/surface.dart` | `SurfaceLevel`、`SurfaceScope`、`chromeSurface` |
| `ui/components/` | 上表组件 |
| `views/shell/` | `AppShell`、桌面侧栏、移动导航、断点 |
| `views/status_page.dart` + `views/status/` | 状态页与 Hero 卡片 |
| `views/settings_page.dart` + `views/settings/` | 设置页与分组 |
| `views/logs_page.dart` | 记录页 |

## 验收

- 4 张 golden：状态页 × 桌面/移动 × 浅色/深色。设置页与记录页由冒烟测试覆盖渲染，不做 golden。
- 断点测试：599 / 600 / 601 / 840 / 841 各断言侧栏或底部导航的存在。
- 主题测试：`Settings.fromJson` 缺字段、脏数据、pureBlack 只影响深色、seed 切换后
  `primary` 与表面角色符合预期。
- 人工检查：浅色/深色、桌面/手机、字号放大 1.3 倍，不出现裁切、重叠、低对比文本。
