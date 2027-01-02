# FileInfra

**选择文件，启动分享，浏览器直接传输。**

[GitHub 下载](https://github.com/zocs/FileInfra/releases) · [Gitee 下载](https://gitee.com/zocs/FileInfra/releases) · [English](README.md) · [更新日志](CHANGELOG.md) · [隐私政策](PRIVACY.md)

只需一台设备安装 FileInfra，其他设备用浏览器即可上传、下载。传输通过局域网或你配置的 VPN，无需账号，也不经过云端中转。使用 Flutter 与 [dufs](https://github.com/sigoden/dufs) 构建。

## 应用预览

| 文件分享 | 扫码连接 | 设置 |
|:---:|:---:|:---:|
| <img src="assets/screenshots/zh/home.png" width="250" alt="FileInfra 文件分享"> | <img src="assets/screenshots/zh/qr.png" width="250" alt="分享二维码"> | <img src="assets/screenshots/zh/settings.png" width="250" alt="FileInfra 设置"> |

截图来自 FileInfra 0.5.14 在 iOS 模拟器中的实际运行。iOS 版仍属于实验性开发版本。

## 开始使用

1. 下载适合设备的安装包。
2. 选择目录或单个文件，点击 **启动服务**。
3. 在另一台设备打开显示的完整地址（包括端口），或扫描二维码。
4. 上传、下载文件；使用完毕后停止服务。

设备之间需要网络可达：同一 Wi-Fi、手机热点或自行配置的 VPN 均可。

## 主要功能

- 分享目录或单个文件，按需允许上传、删除、搜索和打包下载。
- 为文件服务设置用户名与密码。
- 点击地址旁的按钮打开独立 **工具页**，共享文本、离线生成二维码。
- 查看传输日志；支持简体中文、繁體中文、English，以及明暗主题和配色。
- 桌面端支持拖放与托盘；Android 支持通知栏和快捷设置控制。

## 安装包

| 平台 | 下载格式 | 说明 |
|---|---|---|
| Windows x64 | 安装版 .exe 或便携 .zip | Windows 10+，内含 VC++ 运行库 |
| Android | 通用或分架构 .apk | Android 7+；更新时保持同一种 APK 类型 |
| Linux x64 / ARM64 | .AppImage、.deb、.tar.gz | 需要桌面库；旧系统选择 x64 compat 版 |
| macOS Intel / Apple Silicon | macos-x64.zip / macos-arm64.zip | macOS 13+；首次打开请参阅下方说明 |
| iOS | [未签名 IPA](https://github.com/zocs/FileInfra/releases/latest) | iOS 15+；使用 [Sideloadly](https://sideloadly.io/) 或 [AltStore](https://altstore.io/) 签名安装；模拟器前台分享已验证，真机待测试 |

F-Droid 元数据已准备，应用尚未上架。Flutter 不支持 Windows 32 位 x86 GUI。

## 端口与访问权限

当前 Apple 平台开发版默认端口为 **macOS/iOS 5010，其他平台 5000**，避开 macOS 控制中心／AirPlay 接收功能常用的 5000。Apple 平台旧默认端口一次性迁移到 5010，其他自定义端口保留。端口被占用时，应用会显示后续可用端口。工具页通常为文件端口 + 2000（5010 → 7010）；请使用应用实际显示的地址。

应用使用 **HTTP**，监听所有 IPv4 网络接口；请在可信网络或 VPN 中使用。文件服务的密码 **不保护工具页／共享剪贴板**：能访问该端点的设备可以读取或替换共享文本，请勿放入密码等敏感信息。详见 [隐私政策](PRIVACY.md)。

## 常见问题

- Android 无法访问目录：在系统设置中授予请求的所有文件访问权限。
- Windows 其他设备连不上：允许 FileInfra 通过防火墙。
- macOS 版本尚未经过 Apple 签名验证，首次打开时可能提示无法验证开发者。确认安装包来自本仓库后，在终端进入 FileInfra.app 所在目录，执行 `xattr -dr com.apple.quarantine FileInfra.app`，然后重新打开应用。
- Linux 无法启动：检查 GTK、EGL/GLES 库；旧 glibc 系统使用 x64 compat 包。AppImage 仍依赖系统库，缺少 FUSE 可尝试 `--appimage-extract-and-run`。

## 开发

构建环境保持现状。构建耗时、缓存保留和清理记录见[开发维护](DEVELOPMENT_MAINTENANCE.md)。

使用 Flutter **3.47.0** 和 Rust **1.99.1**。Apple 平台需要完整 Xcode 和 CocoaPods。

    flutter pub get
    flutter analyze
    flutter test --no-pub
    bash scripts/build_macos.sh x86_64
    bash scripts/build_ios.sh simulator

构建脚本也支持 macOS aarch64 和未签名 iOS IPA。其他入口：[原生核心](scripts/build_dufs.sh)、[Linux](scripts/build_linux.sh)、[Android Docker](scripts/docker_build_android.sh)。Android 正式版需要原有密钥；FILEINFRA_UNSIGNED_RELEASE=1 用于明确的无签名构建。

验证记录：[macOS](MACOS_VERIFICATION.md) · [iOS](IOS_VERIFICATION.md) · [变更审查](REVIEW_REPORT.md) · [四小时稳定性](STABILITY_VERIFICATION.md) · [发布清单](RELEASE_CHECKLIST.md)。CI 构建各平台产物，必要检查通过后才发布。[报告问题](https://github.com/zocs/FileInfra/issues)。

MIT · Copyright © 2026–2027 Zachary Jiang。感谢 [dufs](https://github.com/sigoden/dufs) 的贡献者。
