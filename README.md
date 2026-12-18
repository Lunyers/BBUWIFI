# BBUWIFI

蚌埠学院校园网（`BBU-WiFi6`，GiWiFi 门户）的一键认证工具，Windows 与 Android 双端，使用 iPad UA 可让电脑占平板槽位。

基于 [zhnsanso/giwifi](https://github.com/zhnsanso/giwifi)（MIT）改写：按蚌埠学院门户实测结果适配协议，补齐认证流程里的边界问题与凭据保护，界面重做为液态玻璃 + 壁纸取色。与学校、校园网运营方、GiWiFi 及上游作者均无隶属或官方合作关系。

**关键词**：蚌埠学院 校园网 GiWiFi BBU-WiFi6 WiFi6 认证 登录 客户端 平板 iPad 电脑 多账号 Windows Android

## 核心功能

- **iPad UA 占平板槽位**：设备类型可选电脑 / 安卓手机 / iPhone / iPad / 自定义 UA，只有 iPad 会被门户判为平板（`device_type=3`），电脑也能占平板位。
- **一键认证**：自动抓门户表单提交；遇到换绑提示会确认后提交换绑并等冷却重试；认证后仍复核在线，未上线继续轮询。
- **独立下线**：一键注销当前会话，不重新认证；下线失败保持在线状态。
- **多账号切换**：设置页胶囊点一下即切，同名更新密码、去重、上限 20 条，密码逐条 DPAPI 加密。
- **壁纸取色 + 液态玻璃**：主题色从桌面壁纸提取（Monet），背景是虚化后的壁纸；卡片、侧栏、导航、对话框统一玻璃材质。
- **凭据保护**：Windows 下密码以 DPAPI 密文存储，界面 / 日志 / 复制的诊断信息都打码不带明文。

## 下载

Releases 页提供两个包：

| 平台 | 文件 | 用法 |
| --- | --- | --- |
| Windows x64 | `BBUWIFI-Windows-x64.zip` | 解压后双击 `BBUWIFI.exe` |
| Android arm64 | `BBUWIFI-Android-arm64.apk` | 主流手机（2018 年后的绝大多数机型） |
| Android armv7 | `BBUWIFI-Android-armeabi-v7a.apk` | 老机型（32 位） |

两个 APK 都是 debug 签名、按 ABI 拆包（从 48 MB 降到 15~17 MB）；需要正式签名可自行用 `flutter build apk --release --split-per-abi` 重打。

macOS / Linux 未提供预编译包，可按下面的「构建」自行编译。

## 蚌埠学院配置

连上 `BBU-WiFi6` 后打开应用，账号密码填学号与统一身份认证密码（门户提示初始密码为 `Bbxy@身份证后6位`）。默认已预置：

```text
服务器地址  http://1.1.3.3
AC 名称     BBXYM8
设备类型    iPad
```

门户请求形如 `http://1.1.3.3/gportal/web/login?wlanuserip=<本机IP>&wlanacname=BBXYM8`。

终端槽位由 User-Agent 决定（门户据此生成 `device_type` 隐藏字段）：Windows / macOS 记为电脑（`1`），安卓手机与安卓平板都记为手机（`2`），只有 iPad 记为平板（`3`）。想让电脑占平板槽位就把设备类型选成 iPad。其他校区请自行测试，参数在设置页可改。

## 本项目的改动

### 门户适配与协议修正

- 登录表单按页面顺序提交多个 `account_type`：蚌埠学院门户同时有隐藏域与下拉框，浏览器两个都发，服务端取最后一个。
- 在线判定加第二判据：该门户 `logout` 页未认证时只回 `错误 3A不在线!`（既无 `si` 也无密码框），改为回退到移动端登录页 `is_mobile=1&pagetype=login` 判断。
- 登录页候选地址去掉 `wlanuserip=10.0.0.1` 调试残留；门户不可达/超时立即报错，不再连等几十秒。
- 限流识别优先看 `resultCode`（数字 `data=102`），中文「频繁/稍后」只作兜底。
- 认证成功仍以 `status=1` 后再复核在线为准，复核判离线会继续轮询而不是直接失败。
- 门户地址自动归一化（补 `http://`、去尾斜杠）。
- 新增独立「下线」：只注销当前会话，不重新认证；下线失败时状态保持在线，不会误报。
- 认证记录保留打码后的门户原始响应（`sign/si/iv/aid/token/cookie/password` → `***`，截断 400 字），复制记录时一并带出。
- 默认服务器与 AC 名称换成蚌埠学院；默认设备类型换成 iPad。

### 凭据与安全

- Windows 下账号密码落盘改用 DPAPI（当前用户作用域）加密，存 `dpapi:<base64>`；旧版明文配置读取时兼容，保存一次后自动转为密文。
- 界面、日志、复制出去的诊断信息都不出现明文密码；取消「记住账号密码」时连账号列表一并清除。
- 认证请求只发往界面配置的校园网认证服务器，不上传任何遥测。

### 多账号

- 设置页账号区顶部一排胶囊：点一下即填入并切换为当前账号，`×` 删除，「新账号」清空输入框等录入。
- 保存时当前账号自动并入列表：同名更新密码、新账号插到最前；列表去重、上限 20 条，脏条目跳过。
- 账号列表里的密码逐条加密，不写明文。

### 界面

- 液态玻璃：`lib/ui/glass.dart` 统一出玻璃参数（BackdropFilter、1px 镜面描边、顶部细高光、底层折射暗边），卡片、侧栏、底部导航、对话框都走同一套。
- 壁纸取色（Monet）：启动时读系统当前壁纸，量化出主色作为全程序 seed 生成配色；取不到（非 Windows、纯色壁纸）回落预设主色。设置页「外观」有开关和取到的色点。
- 窗口背景：把桌面壁纸铺进页面并大半径虚化、压一层底色，玻璃卡片再在其上二次模糊——观感等于「窗口后面被模糊」。
- 主页板块改直角；按钮、胶囊、选项卡保持圆角。
- 字体：Windows 用微软雅黑 UI（回退雅黑 / 苹方 / Segoe），Android 用系统 sans-serif-medium；正文字重整体提到 600。

### 工程与测试

- 修复 `verifyOnline` 离线后死循环、`LoginFailed` 丢响应、`PortalUnreachable` 被吞等 8 处缺陷（详见提交记录）。
- 测试从 17 文件 / 70 用例扩到 20 文件 / 92 用例：新增多 `account_type`、第二在线判据、102 重试、独立下线、DPAPI 存取、账号列表解析与截断、壁纸取色纯函数等用例；`rebind_flow_test` / `mobile_switch_test` 用真实 `HttpServer` 模拟门户，断言未放宽。

## 构建

```bash
flutter pub get
flutter run -d windows          # 或 android
flutter build windows --release # 或 apk
```

需要 Flutter 3.50.x。Android 构建需 Android SDK（platform 35/36、build-tools 35/36）与 JDK 17+；Gradle wrapper 已指向国内镜像。

## 数据与安全

- 记住账号密码时凭据存本机配置文件：Windows 为 `%APPDATA%\bbuwifi\settings.json`（DPAPI 密文），其他平台为明文 `%APPDATA%/bbuwifi`、`~/Library/Application Support/bbuwifi` 等同级目录。请勿分享该文件或含凭据的日志。
- 只应用于你获准使用的校园网账号，并遵守学校与网络运营方的规定；设备槽位与认证行为可能受套餐、门户策略或校区配置限制。
- 提交 issue 时请附脱敏信息（系统、校区、AC 名称、版本），**不要**放账号、密码、Cookie、令牌或完整个人网络信息。

## 许可与致谢

上游：[zhnsanso/giwifi](https://github.com/zhnsanso/giwifi)、[Yanmo552/giwifi-ua-switcher](https://github.com/Yanmo552/giwifi-ua-switcher)。沿用上游 MIT License 与版权声明（见 `LICENSE`），继续分发时请一并保留。GiWiFi、蚌埠学院及相关标识归各自权利人所有，本项目不代表学校官方软件。
