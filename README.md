# GiWiFi 岭南师范学院校园网认证工具

面向岭南师范学院校园网的第三方开源认证工具。项目基于 [Yanmo552/giwifi-ua-switcher](https://github.com/Yanmo552/giwifi-ua-switcher) 的开源实现进行适配与扩展，重点补充了湖光校区门户所需的 `wlanacname`（AC 名称）参数。

> 本项目与学校、校园网运营方及上游项目作者没有隶属或官方合作关系。湖光校区适配根据实际门户响应进行验证；其他校区和网络环境请自行测试。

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

- `GiWiFi-Android.apk`
- `GiWiFi-Windows-x64.zip`
- `GiWiFi-Linux-x64.tar.gz`
- `GiWiFi-macOS-x64.dmg` / `GiWiFi-macOS-x64.zip`：Intel Mac
- `GiWiFi-macOS-arm64.dmg` / `GiWiFi-macOS-arm64.zip`：Apple Silicon Mac

目前未配置 Apple Developer 签名与公证，因此首次打开时，macOS 可能需要在“系统设置 → 隐私与安全性”中手动允许打开。

## 构建

```bash
flutter pub get
flutter run -d windows     # 或 android、linux、macos
flutter build windows      # 或 apk、linux、macos
```

## 湖光校区设置

连接需要认证的校园 Wi-Fi 后，打开应用并填写自己的校园网上网账号和密码。认证服务器默认是 `http://100.100.9.2`；“校园 AC 名称”用于构造门户登录页请求，湖光校区默认值为：

```text
GiWiFi_lnsfHG
```

程序会请求类似下面的登录地址，并解析门户返回的隐藏字段：

```text
http://100.100.9.2/gportal/web/login?wlanacname=GiWiFi_lnsfHG
```

如果其他校区的门户地址使用不同的 `wlanacname`，请在界面中改成该校区实际使用的值。登录页没有返回密码框时，程序会提示检查校园 Wi-Fi 连接、认证服务器和 AC 名称；不能仅凭此提示判断账号密码是否正确。

## 蚌埠学院设置

服务器地址填 `http://1.1.3.3`，AC 名称填 `BBXYM8`。该校区门户与湖光校区是同一套
gportal 协议，区别只有这两项：

```text
http://1.1.3.3/gportal/web/login?wlanuserip=<本机IP>&wlanacname=BBXYM8
```

该门户的登录表单里同时有一个 `account_type` 隐藏域和一个下拉框，浏览器会把两个值
一起提交（服务端取最后一个），程序现在按页面顺序如实提交，不再写死单个值。
另外它的 `logout` 页对未认证请求只回一句 `错误 3A不在线!`（既没有 `si` 也没有密码框），
在线判定会继续看移动端登录页，避免把 `status=1` 的成功认证误判成未上线。

平板/手机槽位的取法：门户按 User-Agent 决定设备类型（`device_type`），Windows 与 macOS
是电脑、安卓手机与安卓平板都算手机，只有 iPad 的 UA 会落到平板槽位（`device_type=3`）。
电脑想占平板槽位时把设备类型选成 iPad。

## 功能

- 选择电脑、安卓手机、iPhone、iPad 等 User-Agent，或填写自定义 UA。
- 一键获取门户登录表单并提交认证。
- 遇到门户要求更换绑定设备时，确认后自动提交换绑并等待冷却，再重试认证。
- 检测当前在线状态；已在线时可确认先下线再切换设备类型。
- 查看最近认证记录并清空日志。
- 可选在本机记住账号密码。

## 数据与安全

- 工具不会将账号、密码或认证日志上传到本项目维护者的服务器；认证请求发送到界面配置的校园网认证服务器。
- 勾选“在本机记住账号密码”时，会把凭据保存到本机配置文件（Windows 为 `%APPDATA%\giwifi_ua_switcher\settings.json`）：Windows 上用 DPAPI（当前用户作用域）加密后存 `dpapi:<base64>`，其他平台仍为明文。仅在个人设备上使用；取消勾选可关闭保存。请勿分享该配置文件或包含个人凭据的日志。
- 本工具只应用于你获准使用的校园网账号，并遵守学校及网络运营方的规定。设备类型选择和认证行为可能受套餐、门户策略或校区配置限制。
- 发现本次对话或测试中曾暴露的密码时，请及时更换，不要将真实账号密码写进 issue、截图或源码。

## 来源与许可

- 上游项目：[Yanmo552/giwifi-ua-switcher](https://github.com/Yanmo552/giwifi-ua-switcher)。感谢原作者提供 Flutter 版本及认证流程实现。本项目保留上游 `LICENSE` 文件中的 MIT 许可与版权声明。
- 本仓库的修改以仓库中的 MIT License 文件为准；继续分发时请保留许可和版权声明。
- GiWiFi、岭南师范学院及相关网络标识归其各自权利人所有。本项目不代表学校官方软件。

## 反馈

请提交 issue 时注明操作系统、所在校区、门户登录 URL 中的 AC 名称、应用版本和脱敏后的错误信息。**不要提交账号、密码、Cookie、认证令牌或完整的个人网络信息。**
