# BBUWIFI

蚌埠学院（BBU，`BBU-WiFi6`）校园网 GiWiFi 门户的第三方开源认证工具，支持设备类型伪装（PC 占平板/手机槽位）、换绑确认、多账号切换与自动重新认证。界面为液态玻璃材质，主题色从桌面壁纸提取（Monet 取色），背景是虚化后的壁纸。

> 与学校、校园网运营方、GiWiFi 及上游项目作者都没有隶属或官方合作关系。本项目基于
> [zhnsanso/giwifi](https://github.com/zhnsanso/giwifi)（湖光校区适配）与
> [Yanmo552/giwifi-ua-switcher](https://github.com/Yanmo552/giwifi-ua-switcher) 的开源实现，
> 按蚌埠学院门户的实测结果做了适配与修正。其他校区请自行测试，参数在设置页可改。

## 平台

一套 Flutter/Dart 代码，覆盖 Android、Windows、Linux、macOS。不支持 iOS。

| 平台 | 形态 |
| --- | --- |
| Android | 手机 / 平板 |
| Windows | 桌面 |
| Linux | 桌面 |
| macOS | 桌面（Intel / Apple Silicon 分别打包） |

macOS 产物按架构拆成 `x64` 与 `arm64` 两份。仓库只有一个 `CI` workflow：`master` 与 Pull Request 跑格式检查、分析和测试，并编译 Linux / Windows / macOS 的 debug 版做冒烟；推送 `v*` 标签时校验版本号，构建四个平台的发布包并自动创建 Release。也可在 Actions 页面手动运行 `CI` 只构建发布包、不发版。

构建产物在对应 workflow artifacts 中下载：

- `BBUWIFI-Android.apk`
- `BBUWIFI-Windows-x64.zip`
- `BBUWIFI-Linux-x64.tar.gz`
- `BBUWIFI-macOS-x64.dmg` / `BBUWIFI-macOS-x64.zip`：Intel Mac
- `BBUWIFI-macOS-arm64.dmg` / `BBUWIFI-macOS-arm64.zip`：Apple Silicon Mac

目前未配置 Apple Developer 签名与公证，因此首次打开时，macOS 可能需要在“系统设置 → 隐私与安全性”中手动允许打开。

## 构建

```bash
flutter pub get
flutter run -d windows     # 或 android、linux、macos
flutter build windows      # 或 apk、linux、macos
```

## 蚌埠学院设置

连接 `BBU-WiFi6` 后打开应用，账号密码填学号与统一身份认证密码（门户提示：初始密码为
`Bbxy@身份证后6位`）。默认已预置：

```text
服务器地址  http://1.1.3.3
AC 名称     BBXYM8
设备类型    iPad
```

门户请求形如：

```text
http://1.1.3.3/gportal/web/login?wlanuserip=<本机IP>&wlanacname=BBXYM8
```

设备槽位由 User-Agent 决定（门户据此生成 `device_type` 隐藏字段）：Windows / macOS 记为电脑（`1`），
安卓手机与安卓平板都记为手机（`2`），只有 iPad 记为平板（`3`）。想让电脑占平板槽位就把设备类型选成 iPad。

## 相比上游的修正

- 登录表单按页面顺序提交多个 `account_type`（蚌埠学院门户同时有隐藏域与下拉框，浏览器两个都发，服务端取最后一个）。
- 在线判定加第二判据：该门户 `logout` 页未认证时只回 `错误 3A不在线!`（既无 `si` 也无密码框），改为再看移动端登录页。
- 登录页候选地址去掉 `wlanuserip=10.0.0.1` 调试残留；连接失败立即报错，不再连等几十秒。
- 限流识别优先用 `resultCode`（`data=102`），不再只认中文关键词。
- 门户地址自动归一化（补 `http://`、去尾斜杠）。
- 新增独立的“下线”按钮（只注销，不重新认证）。
- 认证记录保留打码后的门户原始响应，方便排查；复制记录时一并带出。
- Windows 下密码落盘改用 DPAPI 加密（`core/platform/secret_store.dart`，纯 `dart:ffi`）。
- 界面统一为液态玻璃材质（`lib/ui/glass.dart`）：卡片级 BackdropFilter + 1px 镜面描边，
  背景直接渲染虚化后的桌面壁纸（`lib/core/platform/wallpaper.dart`），主页板块直角、按钮胶囊圆角。
- 字体：Windows 用微软雅黑 UI（对齐 iOS 苹方观感，字重偏厚），Android 用系统 sans-serif-medium。
- 多账号保存与切换、诊断日志、DPAPI 加密、独立下线（见上）。

## 功能

- 选择电脑、安卓手机、iPhone、iPad 等 User-Agent，或填写自定义 UA。
- 一键获取门户登录表单并提交认证。
- 遇到门户要求更换绑定设备时，确认后自动提交换绑并等待冷却，再重试认证。
- 检测当前在线状态；已在线时可确认先下线再切换设备类型；也可单独下线。
- 查看最近认证记录并清空日志。
- 可选在本机记住账号密码（Windows 下加密保存）。
- 多账号：设置页顶部胶囊一键切换，密码逐条加密；本次用于帮别人认证也方便。
- 外观：壁纸取色（取不到时回落到预设主色）、浅色/深色/跟随系统、纯黑背景、四档色彩风格。

## 数据与安全

- 工具不会将账号、密码或认证日志上传到任何服务器；认证请求只发送到界面配置的校园网认证服务器。
- 勾选“在本机记住账号密码”时，会把凭据保存到本机配置文件（Windows 为 `%APPDATA%\bbuwifi\settings.json`）：Windows 上用 DPAPI（当前用户作用域）加密后存 `dpapi:<base64>`，其他平台仍为明文。仅在个人设备上使用；取消勾选可关闭保存。请勿分享该配置文件或包含个人凭据的日志。
- 本工具只应用于你获准使用的校园网账号，并遵守学校及网络运营方的规定。设备类型选择和认证行为可能受套餐、门户策略或校区配置限制。
- 发现密码曾在对话、issue 或截图里暴露过时，请及时更换，不要将真实账号密码写进 issue、截图或源码。

## 来源与许可

- 上游项目：[zhnsanso/giwifi](https://github.com/zhnsanso/giwifi)、[Yanmo552/giwifi-ua-switcher](https://github.com/Yanmo552/giwifi-ua-switcher)。本项目保留上游 `LICENSE` 文件中的 MIT 许可与版权声明。
- 本仓库的修改以仓库中的 MIT License 文件为准；继续分发时请保留许可和版权声明。
- GiWiFi、蚌埠学院及相关网络标识归其各自权利人所有。本项目不代表学校官方软件。

## 反馈

请提交 issue 时注明操作系统、所在校区、门户登录 URL 中的 AC 名称、应用版本和脱敏后的错误信息。**不要提交账号、密码、Cookie、认证令牌或完整的个人网络信息。**
